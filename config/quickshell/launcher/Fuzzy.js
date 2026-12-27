.pragma library
// Small fuzzy scorer: exact > prefix > word-prefix > substring > in-order subsequence.
// Returns -1 for no match; higher is better.
function score(query, text) {
    if (!text) return -1;
    const q = query.toLowerCase(), t = text.toLowerCase();
    if (!q) return 1;
    if (t === q) return 1000;
    if (t.startsWith(q)) return 800 - t.length;
    const words = t.split(/[\s\-_.]+/);
    for (let i = 0; i < words.length; i++)
        if (words[i].startsWith(q)) return 600 - i * 10 - t.length;
    const idx = t.indexOf(q);
    if (idx >= 0) return 400 - idx - t.length;
    // subsequence with gap penalty, bonus for word starts
    let ti = 0, s = 200, last = -1;
    for (let qi = 0; qi < q.length; qi++) {
        const found = t.indexOf(q[qi], ti);
        if (found < 0) return -1;
        if (last >= 0) s -= (found - last - 1) * 3;
        if (found === 0 || /[\s\-_.]/.test(t[found - 1])) s += 8;
        last = found;
        ti = found + 1;
    }
    return Math.max(1, s - t.length);
}

// Best score across several fields, with per-field weights.
function best(query, fields) {
    let top = -1;
    for (const [text, weight] of fields) {
        const s = score(query, text);
        if (s >= 0) top = Math.max(top, s * weight);
    }
    return top;
}

function looksLikeMath(q) {
    return /\d/.test(q) && /^[\d\s.,+\-*/^()%!a-z]+$/i.test(q) && /[+\-*/^%(]|\b(sqrt|sin|cos|tan|log|ln|pi|to|in)\b/i.test(q);
}
