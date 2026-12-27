# jollof additions to amar-jay's zsh config, sourced at the end of .zshrc.

# The welcome banner prints during startup; keep powerlevel10k's instant prompt quiet about it.
typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet

export PATH="$HOME/.local/bin:$PATH"   # the jollof CLI and other user tools
export EDITOR=${EDITOR:-nvim} VISUAL=${VISUAL:-nvim}

# Wallpaper colours for the prompt, fzf and autosuggestions (written by `jollof theme apply`).
# New shells pick up a new palette.
_jollof_colors=${XDG_STATE_HOME:-$HOME/.local/state}/jollof/zsh-colors.zsh
[[ -r $_jollof_colors ]] && source $_jollof_colors
unset _jollof_colors

# zoxide: `z dir` jumps to a frecent directory, `zi` picks one with fzf.
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# fzf: Ctrl-R history, Ctrl-T files, Alt-C cd. fd lists files (hidden ones too, not .git).
if (( $+commands[fzf] )); then
    source <(fzf --zsh)
    if (( $+commands[fd] )); then
        export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
        export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
        export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
    fi
fi

# eza for listings, bat for viewing; both use the terminal's (wallpaper) palette.
if (( $+commands[eza] )); then
    alias ls='eza --icons=auto --group-directories-first'
    alias ll='ls -l --git'
    alias la='ll -a'
    alias lt='eza --tree --level=2 --icons=auto'
fi
if (( $+commands[bat] )); then
    export BAT_THEME=ansi
    export MANPAGER="sh -c 'col -bx | bat -l man -p'"
    alias cat='bat --paging=never --style=plain'
fi

# lazygit: the wallpaper theme is layered over your own config.yml (Hyprland sets this too, for
# lazygit started outside zsh)
export LG_CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/config.yml,${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/jollof.yml"

# yazi: `y` opens it and cds into the directory you were in when you quit.
y() {
    local tmp cwd
    tmp=$(mktemp -t yazi-cwd.XXXXXX)
    yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp"
    [[ -n $cwd && $cwd != $PWD ]] && builtin cd -- "$cwd"
    rm -f -- "$tmp"
}
