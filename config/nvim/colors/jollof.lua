-- jollof: a colourscheme built from the wallpaper's Material You palette.
-- `jollof theme apply` (matugen) writes the palette to ~/.local/state/jollof/nvim-palette.lua;
-- while this scheme is active, a new palette is applied live. Use it with `:colorscheme jollof`
-- or set colorscheme = "jollof" in lua/common/lazy.lua.

local state_dir = (vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")) .. "/jollof"
local palette_file = state_dir .. "/nvim-palette.lua"

local ok, c = pcall(dofile, palette_file)
if not ok or type(c) ~= "table" then
    c = { -- Material baseline (dark) until a wallpaper palette exists
        mode = "dark", bg = "#141218", bg_dim = "#0f0d13", bg_low = "#1d1b20", bg_float = "#211f26",
        bg_high = "#2b2930", bg_highest = "#36343b", fg = "#e6e0e9", fg_variant = "#cac4d0",
        outline = "#938f99", outline_variant = "#49454f", primary = "#d0bcff", on_primary = "#381e72",
        primary_container = "#4f378b", on_primary_container = "#eaddff", secondary = "#ccc2dc",
        secondary_container = "#4a4458", on_secondary_container = "#e8def8", tertiary = "#efb8c8",
        on_tertiary = "#492532", tertiary_container = "#633b48", on_tertiary_container = "#ffd8e4",
        error = "#f2b8b5", error_container = "#8c1d18", on_error_container = "#f9dedc",
        red = "#ffb4ab", green = "#a6d49b", yellow = "#e6c97a", blue = "#a8c8ff", magenta = "#f0b4e8", cyan = "#82d3d0",
    }
end

-- mix two #rrggbb colours: t = 0 gives a, 1 gives b
local function mix(a, b, t)
    local function ch(h, i) return tonumber(h:sub(i, i + 1), 16) end
    local out = "#"
    for i = 2, 6, 2 do
        out = out .. string.format("%02x", math.floor(ch(a, i) * (1 - t) + ch(b, i) * t + 0.5))
    end
    return out
end

vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then vim.cmd("syntax reset") end
vim.o.background = c.mode == "light" and "light" or "dark"
vim.o.termguicolors = true
vim.g.colors_name = "jollof"

local groups = {
    -- editor
    Normal = { fg = c.fg, bg = c.bg },
    NormalNC = { fg = c.fg, bg = c.bg },
    NormalFloat = { fg = c.fg, bg = c.bg_float },
    FloatBorder = { fg = c.outline_variant, bg = c.bg_float },
    FloatTitle = { fg = c.primary, bg = c.bg_float, bold = true },
    Cursor = { fg = c.bg, bg = c.primary },
    CursorLine = { bg = c.bg_low },
    CursorColumn = { bg = c.bg_low },
    ColorColumn = { bg = c.bg_low },
    CursorLineNr = { fg = c.primary, bold = true },
    LineNr = { fg = c.outline_variant },
    SignColumn = { bg = c.bg },
    FoldColumn = { fg = c.outline_variant, bg = c.bg },
    Folded = { fg = c.fg_variant, bg = c.bg_low },
    Visual = { bg = mix(c.bg, c.primary, 0.28) },
    Search = { fg = c.on_tertiary_container, bg = c.tertiary_container },
    IncSearch = { fg = c.on_tertiary, bg = c.tertiary, bold = true },
    CurSearch = { link = "IncSearch" },
    Substitute = { link = "IncSearch" },
    MatchParen = { fg = c.primary, bold = true, underline = true },
    Pmenu = { fg = c.fg, bg = c.bg_float },
    PmenuSel = { fg = c.on_secondary_container, bg = c.secondary_container, bold = true },
    PmenuSbar = { bg = c.bg_high },
    PmenuThumb = { bg = c.outline },
    PmenuKind = { fg = c.tertiary, bg = c.bg_float },
    PmenuExtra = { fg = c.fg_variant, bg = c.bg_float },
    WildMenu = { link = "PmenuSel" },
    StatusLine = { fg = c.fg_variant, bg = c.bg_float },
    StatusLineNC = { fg = c.outline, bg = c.bg_low },
    TabLine = { fg = c.fg_variant, bg = c.bg_low },
    TabLineSel = { fg = c.on_primary_container, bg = c.primary_container, bold = true },
    TabLineFill = { bg = c.bg_dim },
    WinBar = { fg = c.fg_variant, bg = c.bg },
    WinBarNC = { fg = c.outline, bg = c.bg },
    WinSeparator = { fg = c.outline_variant },
    VertSplit = { link = "WinSeparator" },
    NonText = { fg = c.outline_variant },
    Whitespace = { fg = c.outline_variant },
    EndOfBuffer = { fg = c.bg },
    SpecialKey = { fg = c.outline_variant },
    Conceal = { fg = c.outline },
    Directory = { fg = c.primary },
    Title = { fg = c.primary, bold = true },
    ErrorMsg = { fg = c.error, bold = true },
    WarningMsg = { fg = c.yellow },
    MoreMsg = { fg = c.green },
    ModeMsg = { fg = c.fg_variant, bold = true },
    Question = { fg = c.blue },
    QuickFixLine = { bg = c.bg_high, bold = true },
    SpellBad = { undercurl = true, sp = c.error },
    SpellCap = { undercurl = true, sp = c.yellow },
    SpellLocal = { undercurl = true, sp = c.cyan },
    SpellRare = { undercurl = true, sp = c.magenta },
    DiffAdd = { bg = mix(c.bg, c.green, 0.18) },
    DiffChange = { bg = mix(c.bg, c.blue, 0.14) },
    DiffDelete = { fg = mix(c.bg, c.red, 0.6), bg = mix(c.bg, c.red, 0.14) },
    DiffText = { bg = mix(c.bg, c.blue, 0.32) },
    Added = { fg = c.green },
    Changed = { fg = c.blue },
    Removed = { fg = c.red },

    -- syntax
    Comment = { fg = c.outline, italic = true },
    Constant = { fg = c.tertiary },
    String = { fg = c.green },
    Character = { fg = c.green },
    Number = { fg = c.yellow },
    Float = { link = "Number" },
    Boolean = { fg = c.yellow, bold = true },
    Identifier = { fg = c.fg },
    Function = { fg = c.primary },
    Statement = { fg = c.magenta },
    Keyword = { fg = c.magenta },
    Conditional = { link = "Keyword" },
    Repeat = { link = "Keyword" },
    Label = { fg = c.secondary },
    Exception = { fg = c.red },
    Operator = { fg = c.fg_variant },
    PreProc = { fg = c.cyan },
    Include = { fg = c.magenta },
    Define = { fg = c.magenta },
    Macro = { fg = c.cyan },
    Type = { fg = c.blue },
    StorageClass = { fg = c.magenta },
    Structure = { fg = c.blue },
    Typedef = { fg = c.blue },
    Special = { fg = c.cyan },
    SpecialChar = { fg = c.yellow },
    Tag = { fg = c.primary },
    Delimiter = { fg = c.fg_variant },
    SpecialComment = { fg = c.fg_variant, italic = true },
    Debug = { fg = c.red },
    Underlined = { underline = true },
    Error = { fg = c.error },
    Todo = { fg = c.on_tertiary_container, bg = c.tertiary_container, bold = true },

    -- treesitter
    ["@variable"] = { fg = c.fg },
    ["@variable.builtin"] = { fg = c.red, italic = true },
    ["@variable.parameter"] = { fg = c.secondary, italic = true },
    ["@variable.member"] = { fg = c.fg_variant },
    ["@property"] = { fg = c.fg_variant },
    ["@constant"] = { link = "Constant" },
    ["@constant.builtin"] = { fg = c.tertiary, bold = true },
    ["@module"] = { fg = c.cyan },
    ["@string"] = { link = "String" },
    ["@string.escape"] = { fg = c.cyan },
    ["@string.regexp"] = { fg = c.cyan },
    ["@string.special.url"] = { fg = c.blue, underline = true },
    ["@function"] = { link = "Function" },
    ["@function.builtin"] = { fg = c.primary, italic = true },
    ["@function.method"] = { fg = c.primary },
    ["@function.macro"] = { fg = c.cyan },
    ["@constructor"] = { fg = c.blue },
    ["@keyword"] = { link = "Keyword" },
    ["@keyword.function"] = { fg = c.magenta, italic = true },
    ["@keyword.return"] = { fg = c.magenta, bold = true },
    ["@keyword.operator"] = { fg = c.magenta },
    ["@operator"] = { link = "Operator" },
    ["@type"] = { link = "Type" },
    ["@type.builtin"] = { fg = c.blue, italic = true },
    ["@attribute"] = { fg = c.yellow },
    ["@tag"] = { fg = c.primary },
    ["@tag.attribute"] = { fg = c.secondary, italic = true },
    ["@tag.delimiter"] = { fg = c.outline },
    ["@punctuation"] = { fg = c.fg_variant },
    ["@punctuation.bracket"] = { fg = c.fg_variant },
    ["@comment"] = { link = "Comment" },
    ["@comment.todo"] = { link = "Todo" },
    ["@comment.error"] = { fg = c.on_error_container, bg = c.error_container, bold = true },
    ["@comment.warning"] = { fg = c.bg, bg = c.yellow, bold = true },
    ["@comment.note"] = { fg = c.bg, bg = c.blue, bold = true },
    ["@markup.heading"] = { fg = c.primary, bold = true },
    ["@markup.strong"] = { bold = true },
    ["@markup.italic"] = { italic = true },
    ["@markup.link"] = { fg = c.blue, underline = true },
    ["@markup.raw"] = { fg = c.green },
    ["@markup.list"] = { fg = c.tertiary },
    ["@diff.plus"] = { fg = c.green },
    ["@diff.minus"] = { fg = c.red },
    ["@diff.delta"] = { fg = c.blue },
    ["@lsp.type.namespace"] = { link = "@module" },
    ["@lsp.type.parameter"] = { link = "@variable.parameter" },
    ["@lsp.type.property"] = { link = "@property" },

    -- diagnostics and LSP
    DiagnosticError = { fg = c.error },
    DiagnosticWarn = { fg = c.yellow },
    DiagnosticInfo = { fg = c.blue },
    DiagnosticHint = { fg = c.cyan },
    DiagnosticOk = { fg = c.green },
    DiagnosticVirtualTextError = { fg = c.error, bg = mix(c.bg, c.error, 0.1) },
    DiagnosticVirtualTextWarn = { fg = c.yellow, bg = mix(c.bg, c.yellow, 0.1) },
    DiagnosticVirtualTextInfo = { fg = c.blue, bg = mix(c.bg, c.blue, 0.1) },
    DiagnosticVirtualTextHint = { fg = c.cyan, bg = mix(c.bg, c.cyan, 0.1) },
    DiagnosticUnderlineError = { undercurl = true, sp = c.error },
    DiagnosticUnderlineWarn = { undercurl = true, sp = c.yellow },
    DiagnosticUnderlineInfo = { undercurl = true, sp = c.blue },
    DiagnosticUnderlineHint = { undercurl = true, sp = c.cyan },
    LspReferenceText = { bg = c.bg_high },
    LspReferenceRead = { bg = c.bg_high },
    LspReferenceWrite = { bg = c.bg_high, underline = true },
    LspInlayHint = { fg = c.outline, bg = c.bg_low, italic = true },
    LspSignatureActiveParameter = { fg = c.tertiary, bold = true },

    -- plugins (gitsigns, telescope, snacks, which-key, neo-tree, flash, mini, lazy, noice)
    GitSignsAdd = { fg = c.green },
    GitSignsChange = { fg = c.blue },
    GitSignsDelete = { fg = c.red },
    TelescopeNormal = { link = "NormalFloat" },
    TelescopeBorder = { link = "FloatBorder" },
    TelescopeTitle = { fg = c.on_primary, bg = c.primary, bold = true },
    TelescopeSelection = { link = "PmenuSel" },
    TelescopeMatching = { fg = c.primary, bold = true },
    TelescopePromptPrefix = { fg = c.primary },
    SnacksPickerMatch = { fg = c.primary, bold = true },
    SnacksPickerDir = { fg = c.outline },
    SnacksIndent = { fg = c.bg_highest },
    SnacksIndentScope = { fg = c.primary },
    SnacksDashboardHeader = { fg = c.primary },
    SnacksDashboardKey = { fg = c.tertiary },
    SnacksDashboardIcon = { fg = c.primary },
    SnacksDashboardDesc = { fg = c.fg_variant },
    SnacksDashboardFooter = { fg = c.outline },
    WhichKey = { fg = c.primary },
    WhichKeyGroup = { fg = c.tertiary },
    WhichKeyDesc = { fg = c.fg },
    WhichKeySeparator = { fg = c.outline },
    NeoTreeNormal = { fg = c.fg, bg = c.bg_dim },
    NeoTreeNormalNC = { fg = c.fg, bg = c.bg_dim },
    NeoTreeDirectoryIcon = { fg = c.primary },
    NeoTreeRootName = { fg = c.primary, bold = true },
    FlashLabel = { fg = c.on_tertiary, bg = c.tertiary, bold = true },
    FlashMatch = { fg = c.fg, bg = c.bg_highest },
    FlashCurrent = { link = "IncSearch" },
    MiniIconsAzure = { fg = c.blue },
    MiniIconsBlue = { fg = c.blue },
    MiniIconsCyan = { fg = c.cyan },
    MiniIconsGreen = { fg = c.green },
    MiniIconsGrey = { fg = c.fg_variant },
    MiniIconsOrange = { fg = c.tertiary },
    MiniIconsPurple = { fg = c.magenta },
    MiniIconsRed = { fg = c.red },
    MiniIconsYellow = { fg = c.yellow },
    LazyH1 = { fg = c.on_primary, bg = c.primary, bold = true },
    LazyButtonActive = { link = "PmenuSel" },
    NoiceCmdlinePopupBorder = { fg = c.primary },
    NoiceCmdlineIcon = { fg = c.primary },
}

for name, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, name, spec)
end

-- terminal buffers use the palette too
local term = { c.bg_highest, c.red, c.green, c.yellow, c.blue, c.magenta, c.cyan, c.fg_variant }
for i, col in ipairs(term) do
    vim.g["terminal_color_" .. (i - 1)] = col
    vim.g["terminal_color_" .. (i + 7)] = mix(col, c.fg, 0.25)
end

-- Re-apply when the wallpaper (and so the palette) changes. matugen replaces the file, so
-- watch the directory; debounce the burst of events from one write.
if not vim.g.jollof_palette_watch then
    vim.g.jollof_palette_watch = true
    vim.fn.mkdir(state_dir, "p")
    local watcher, timer = vim.uv.new_fs_event(), vim.uv.new_timer()
    watcher:start(state_dir, {}, function(_, name)
        if name ~= "nvim-palette.lua" then return end
        timer:start(150, 0, vim.schedule_wrap(function()
            if vim.g.colors_name == "jollof" then vim.cmd.colorscheme("jollof") end
        end))
    end)
end
