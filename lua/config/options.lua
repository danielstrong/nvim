-- ~/.local/share/nvim/lazy/LazyVim/lua/lazyvim
-- ~/.local/share/nvim/lazy/LazyVim/lua/lazyvim/config/options.lua
vim.g.mapleader = "|"
vim.g.maplocalleader = "\\"
-- vim.g.lazyvim_lua_lsp = "emmylua_ls"

vim.g.snacks_animate = false
-- vim.g.lazyvim_ui_statuscolumn = false
-- vim.g.lazyvim_picker = "fzf"
vim.g.lazyvim_picker = "snacks"
-- vim.g.lazyvim_explorer = "neo-tree"
vim.g.lazyvim_explorer = "snacks"
vim.g.lazyvim_cmp = "blink.cmp"
vim.g.lazyvim_mini_snippets_in_completion = false
vim.g.deprecation_warnings = true
vim.g.lazyvim_prettier_needs_config = true
vim.g.lazyvim_eslint_auto_format = false
-- vim.g.lazyvim_ruby_lsp = "ruby_lsp"
-- vim.g.lazyvim_ruby_formatter = "rubocop"
-- vim.opt_local.spell = true
--
-- enable coreui2  see :help ui2
vim.opt.messagesopt:append({ "timeout:4000", "maxheight:1" })

require("vim._core.ui2").enable({
    enable = true,
    msg = {
        -- targets = "pager",
        -- targets = {
        --     default = "cmd",
        --     progress = "msg",
        --     -- list_cmd = "pager",
        --     --echomsg = "pager",
        --     --bufwrite = "pager",
        --     --verbose = "pager",
        -- },
        cmd = {
            -- height = 1, -- Maximum height while expanded
        },
        -- dialog = { -- Options related to dialog window.
        --     height = 1, -- Maximum height.
        -- },
        msg = { -- Options related to msg window.
            height = 1, -- Maximum height.
            -- timeout = 4000, -- Time a message is visible in the message window.
        },
        pager = {
            height = 15,
        },
    },
})

-- vim.opt.title = true
-- vim.opt.titlestring = "hii"
vim.opt.cmdheight = 1 -- keep the cmdline row reserved/stable instead of floating over the buffer (see laststatus=0 below for the space savings)
vim.opt.autowrite = false
vim.opt.autoread = true
-- only set clipboard if not in ssh, to make sure the OSC 52
-- integration works automatically.

if vim.env.SSH_CONNECTION then
    vim.g.clipboard = {
        name = "OSC 52",
        copy = {
            ["+"] = require("vim.ui.clipboard.osc52").copy("+"),
            ["*"] = require("vim.ui.clipboard.osc52").copy("*"),
        },
        paste = {
            ["+"] = require("vim.ui.clipboard.osc52").paste("+"),
            ["*"] = require("vim.ui.clipboard.osc52").paste("*"),
        },
    }
end
vim.opt.clipboard = "unnamedplus"
vim.opt.completeopt = "menu,menuone,noselect"
vim.opt.conceallevel = 0 -- disable concealing markup in markdown files and similiar
vim.opt.confirm = true -- Confirm to save changes before exiting modified buffer
vim.opt.cursorline = true -- Enable highlighting of the current line
vim.opt.expandtab = true -- Use spaces instead of tabs
-- vim.opt.fillchars = {
--     foldopen = "",
--     foldclose = "",
--     fold = " ",
--     foldsep = " ",
--     diff = "╱",
--     eob = " ",
-- }
vim.opt.fillchars = {
    foldopen = "▼",
    foldclose = "▶",
    horiz = "─",
    fold = "-",
    foldsep = "│",
    diff = " ",
    eob = "~",
}
vim.opt.foldlevel = 99
vim.opt.backup = false
vim.opt.writebackup = false
vim.opt.foldmethod = "indent"
vim.opt.foldtext = ""
vim.opt.formatexpr = "v:lua.LazyVim.format.formatexpr()"
vim.opt.formatoptions = "jcroqlnt" -- this was here as a comment before: tcqj
-- vim.opt.formatoptions = "jcroqln" -- this was here as a comment before: tcqj -- then after this is was this: jcroqlnt -- current version has no t to prevent it from wrapping when typing, not sure if this has negative effects with lsp auto format..
-- vim.opt.textwidth = 80
vim.opt.grepformat = "%f:%l:%c:%m"
vim.opt.grepprg = "rg --vimgrep"
vim.opt.ignorecase = true -- Ignore case
vim.opt.inccommand = "split" --nosplit -- preview incremental substitute
vim.opt.jumpoptions = "view"
-- vim.opt.showtabline = 0
vim.opt.laststatus = 0 -- no per-window statusline; custom statusbar is merged into the cmdline row via 'ruler'/'rulerformat' below
vim.opt.linebreak = true -- Wrap lines at convenient points
vim.opt.list = false
-- vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣", extends = "…" }
-- vim.opt.listchars = {
--     tab = "▸ ",
--     trail = "·",
--     extends = "»",
--     precedes = "«",
--     nbsp = "¬",
--     eol = "↲",
-- }
-- vim.opt.listchars = {
--     tab = "» ",
--     trail = "·",
--     eol = "¬",
--     nbsp = "␣",
--     extends = "❯",
--     precedes = "❮",
--     lead = " ",
--     multispace = "· ",
-- }
vim.opt.listchars = {
    tab = "▸ ",
    trail = "·",
    lead = "·",
    eol = "↲",
    nbsp = "␣",
    extends = "❯",
    precedes = "❮",
    multispace = "» ",
}
vim.opt.mouse = "a" -- Enable mouse mode
vim.opt.number = true -- Print line number
vim.opt.pumblend = 10 -- Popup blend
vim.opt.pumheight = 10 -- Maximum number of entries in a popup
vim.opt.swapfile = false
vim.opt.relativenumber = false -- Relative line numbers
vim.opt.ruler = true -- shown on the cmdline row (laststatus=0), formatted via 'rulerformat' below
vim.opt.scrolloff = 4 -- Lines of context
-- opt.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "help", "globals", "skiprtp", "folds" }
-- opt.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "winpos", "help", "globals", "skiprtp", "folds", "localoptions" }
-- opt.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "winpos", "help", "folds", "globals", "localoptions" }
vim.opt.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "winpos", "help", "globals", "localoptions" }
--vim.o.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions"
-- opt.sessionoptions = { "blank", "buffers", "curdir", "folds", "help", "tabpages", "winsize", "winpos", "terminal", "localoptions" }
vim.opt.shortmess:append({ S = false, W = true, I = true, c = true, C = true })
vim.opt.showmode = false -- Dont show mode, use colors in statusline instead
vim.opt.sidescrolloff = 8 -- Columns of context
vim.opt.signcolumn = "yes" -- Always show the signcolumn, otherwise it would shift the text each time
vim.opt.smartcase = true -- Don't ignore case with capitals
vim.opt.smartindent = true -- Insert indents automatically
vim.opt.smoothscroll = false
vim.opt.spelllang = { "en" }
vim.opt.splitbelow = true -- Put new windows below current
vim.opt.splitkeep = "screen"
vim.opt.splitright = true -- Put new windows right of current
vim.opt.statuscolumn = [[%!v:lua.LazyVim.statuscolumn()]]
vim.opt.tabstop = 2 -- Number of spaces tabs count for — how many columns wide an actual <Tab> character (\t) is displayed as. Purely visual for existing tabs in the file.
vim.opt.softtabstop = 2 -- Number of spaces tabs count for — how many columns the <Tab> key and <BS> move/delete in insert mode, when editing. With your config (expandtab likely on elsewhere), pressing Tab inserts spaces up to this width, and Backspace removes that many as if it were one tabstop.
vim.opt.shiftwidth = 2 -- Size of an indent — how many columns autoindent operations use: >>, <<, ==, and smartindent/autoindent behavior. This is what controls indent width when Neovim auto-indents code.
--  In short: tabstop = display width of literal tabs, softtabstop = editing behavior for the Tab/Backspace keys, shiftwidth = indentation commands. All three are set to 4 here so they behave consistently, but they're independent settings that can diverge
--  (e.g., tabstop=8, softtabstop=4, shiftwidth=4 is a common combo for files with real tabs but 4-space visual indents).
vim.opt.shiftround = true -- Round indent
vim.opt.breakindent = true -- default for lazyvim was false
vim.opt.termguicolors = true -- True color support
vim.opt.timeoutlen = 1000
vim.opt.timeout = false
vim.opt.ttimeoutlen = vim.g.is_mac and 0 or 15
vim.opt.ttimeout = true
-- vim.opt.ttimeout = not vim.g.is_mac
-- vim.opt.ttimeoutlen = vim.g.is_mac and 0 or 0
-- vim.opt.ttimeout = true
-- vim.opt.ttimeoutlen = vim.g.is_mac and 0 or 0
vim.opt.undofile = true
vim.opt.undolevels = 10000
vim.opt.updatetime = 200 -- Save swap file and trigger CursorHold
vim.opt.virtualedit = "block" -- Allow cursor to move where there is no text in visual block mode
vim.opt.wildmode = "longest:full,full" -- Command-line completion mode
vim.opt.winminwidth = 5 -- Minimum window width
vim.opt.wrap = false -- Disable line wrap

-- Fix markdown indentation settings
vim.g.markdown_recommended_style = 0

vim.filetype.add({
    extension = {
        env = "sh",
        apex = "apexcode",
        cls = "apexcode",
        trigger = "apexcode",
        page = "visualforce",
        component = "visualforce",
        godpowers = "xml",
        abilities = "xml",
        tactics = "xml",
    },
    filename = {
        [".env"] = "sh",
    },
    pattern = {
        ["%.env%.[%w_.-]+"] = "sh",
        ["%.cls"] = "apexcode",
    },
})
-- custom fold line
local function custom_fold_text()
    local foldstart = vim.v.foldstart
    local line = vim.fn.getline(foldstart)
    local total_lines = vim.v.foldend - vim.v.foldstart + 0

    -- Build the fold-start line as highlighted chunks (treesitter, falling
    -- back to legacy syntax) so returning a list preserves highlighting
    -- instead of the plain "Folded" color a plain string would get.
    local chunks = {}
    for i = 1, #line do
        local char = line:sub(i, i)
        local ok, captures = pcall(vim.treesitter.get_captures_at_pos, 0, foldstart - 1, i - 1)
        local hl
        if ok and #captures > 0 then
            hl = "@" .. captures[#captures].capture
        else
            hl = vim.fn.synIDattr(vim.fn.synID(foldstart, i, 1), "name")
        end
        if hl == "" then
            hl = "Folded"
        end

        local last = chunks[#chunks]
        if last and last[2] == hl then
            last[1] = last[1] .. char
        else
            table.insert(chunks, { char, hl })
        end
    end

    table.insert(chunks, { string.format(" --- [%d lines] ", total_lines), "Comment" })
    return chunks
end

_G.custom_fold_text = custom_fold_text
vim.opt.foldtext = "v:lua.custom_fold_text()"

-- vim.opt.foldtext = "foldtext()"
-- custom status line
-- vim.g.mode_colors = {
--     n = "StatusLineSection",
--     v = "StatusLineSectionV",
--     ["^V"] = "StatusLineSectionV", -- ^V (visual block)
--     i = "StatusLineSectionI",
--     c = "StatusLineSectionC",
--     r = "StatusLineSectionR",
-- }
--
-- vim.g.statusline_left = "[%n]%#StatusLine# %<%f%r%h%m%w"
-- vim.g.statusline_extra_right = ""
--
-- function StatusLineRenderer()
--     local m = vim.fn.mode():lower()
--     local hl = "%#" .. (vim.g.mode_colors[m] or vim.g.mode_colors.n) .. "#"
--     return hl .. vim.g.statusline_left .. " %=" .. vim.g.statusline_extra_right .. " %y %-14.(%l,%c%V%)%P "
-- end

-- only set default statusline once on initial startup
-- if vim.fn.has("vim_starting") == 1 then
-- vim.o.statusline = vim.g.statusline_left
-- end

-- local statusline_group = vim.api.nvim_create_augroup("statusline_update", { clear = true })

-- show focussed buffer statusline
-- vim.api.nvim_create_autocmd({ "FocusGained", "VimEnter", "WinEnter", "BufWinEnter" }, {
--     group = statusline_group,
--     callback = function()
--          vim.wo.statusline = "%!v:lua.StatusLineRenderer()"
--     end,
-- })

-- show blurred buffer statusline
-- vim.api.nvim_create_autocmd({ "FocusLost", "VimLeave", "WinLeave" }, {
--     group = statusline_group,
--     callback = function()
--          vim.wo.statusline = ""
--     end,
-- })

-- native statusline with filetype appended
-- opt.statusline = "[%n] %<%f %h%m%r%=%-14.(%l,%c%V%) %P %y"
-- opt.statusline = "[%n] %<%f%r%h%m%w %= %y %-14.(%l,%c%V%)%P "

-- neovim's actual built-in default statusline (see `nvim --clean` vim.o.statusline) with filetype appended
local nvim_default_statusline = table.concat({
    -- [[%<%f %a%h%w%m%r ]],
    [[%<%f %{% v:lua.require('custom-utils.buffer_numbers').ruler_slot() %}%a%h%w%m%r ]],
    [[%{% v:lua.require('vim._core.util').term_exitcode() %}]],
    [[%=]],
    [[%{% luaeval('(package.loaded[''vim.ui''] and vim.api.nvim_get_current_win() == tonumber(vim.g.actual_curwin or -1) and vim.ui.progress_status()) or '''' ')%}]],
    [[%{% &showcmdloc == 'statusline' ? '%-10.S ' : '' %}]],
    [[%{% exists('b:keymap_name') ? '<'..b:keymap_name..'> ' : '' %}]],
    [[%{% &busy > 0 ? '◐ ' : '' %}]],
    [[%{% luaeval('(package.loaded[''custom-utils.lsp_progress''] and require(''custom-utils.lsp_progress'').status()) or ''''')%}]],
    [[%{% luaeval('(package.loaded[''vim.diagnostic''] and next(vim.diagnostic.count()) and vim.diagnostic.status() .. '''') or ''''') %}]],
    [[ %Y]],
    [[ %{% &ruler ? ( &rulerformat == '' ? '%-14.(%l,%c%V%) %P' : &rulerformat ) : '' %} ]],
})

local nvim_short_statusline = table.concat({
    -- [[%<%f %a%h%w%m%r ]],
    [[%<%f %{% v:lua.require('custom-utils.buffer_numbers').ruler_slot() %}%a%h%w%m%r ]],
    [[%{% v:lua.require('vim._core.util').term_exitcode() %}]],
    [[%=]],
    [[%{% &ruler ? ( &rulerformat == '' ? '%-14.(%l,%c%V%) %P' : &rulerformat ) : '' %}]],
})
vim.opt.statusline = nvim_short_statusline

-- vim.keymap.set("n", "<localleader>QD", function()
--     opt.statusline = nvim_default_statusline
-- end)
-- vim.keymap.set("n", "<localleader>QF", function()
--     opt.statusline = orig_statusline
-- end)
-- vim.keymap.set("n", "<localleader>QG", function()
--     opt.statusline = "[%n] %<%f%r%h%m%w %= %y %-14.(%l,%c%V%)%P "
-- end)
-- vim.keymap.set("n", "<localleader>QH", function()
--     opt.statusline = "[%n] %<%f %a%w%h%m%r%=%S %k%y %-14.(%l,%c%V%) %P "
-- end)
-- opt.statusline = "[%n] %<%f %a%w%h%m%r%=%S %k%y %-14.(%l,%c%V%) %P "
-- opt.statusline =
-- "%<%f %h%w%m%r %{% v:lua.require('vim._core.util').term_exitcode() %}%=%{% luaeval('(package.loaded[''vim.ui''] and vim.api.nvim_get_current_win() == tonumber(vim.g.actual_curwin or -1) and vim.ui.progress_status()) or '''' ')%}%{% &showcmdloc == 'statusline' ? '%-10.S ' : '' %}%{% exists('b:keymap_name') ? '<'..b:keymap_name..'> ' : '' %}%{% &busy > 0 ? '◐ ' : '' %}%{% luaeval('(package.loaded[''vim.diagnostic''] and next(vim.diagnostic.count()) a nd vim.diagnostic.status() .. '' '') or '''' ') %}%{% &ruler ? ( &rulerformat == '' ? '%-14.(%l,%c%V%) %P' : &rulerf ormat ) : '' %}"

-- merge statusbar into the cmdline row (laststatus=0 above removes the separate
-- statusline row) via 'ruler'/'rulerformat': normal cmdline input/output and
-- messages keep the left side of the row, this renders on the right side.
-- NOTE: a non-empty 'statusline' takes precedence over 'ruler'/'rulerformat',
-- so this forces 'statusline' back to empty even though QD above sets it.
-- opt.statusline = ""

-- 'rulerformat' defaults to a 17-char-wide field; wrap in %60(...%) so the
-- diagnostics/lsp/filetype content isn't silently truncated (shown as a
-- leading "<") before the position/percentage at the end.
local statusbar_ruler = table.concat({
    [[%60(]],
    [[%{% v:lua.require('vim._core.util').term_exitcode() %}]],
    [[%{% luaeval('(package.loaded[''vim.ui''] and vim.api.nvim_get_current_win() == tonumber(vim.g.actual_curwin or -1) and vim.ui.progress_status()) or '''' ')%}]],
    [[%{% exists('b:keymap_name') ? '<'..b:keymap_name..'> ' : '' %}]],
    [[%{% &busy > 0 ? '◐ ' : '' %}]],
    [[%{% luaeval('(package.loaded[''custom-utils.lsp_progress''] and require(''custom-utils.lsp_progress'').status()) or ''''')%}]],
    -- [[ %<%t]],
    [[%{% luaeval('(package.loaded[''githunks''] and require(''githunks'').status()) or ''''') %}]],
    [[%{% luaeval('(package.loaded[''vim.diagnostic''] and vim.diagnostic.status() ~= '''' and ('' '' .. vim.diagnostic.status())) or ''''') %}]],
    [[ %Y ]],
    [[ %-14.(%l,%c%V%) %P ]],
    [[%)]],
})
vim.opt.rulerformat = statusbar_ruler

-- This isolates marks, history, recent files, etc per project instead of sharing them globally
-- vim.opt.exrc = true
-- vim.opt.secure = true
local workspace_path = vim.fn.getcwd()
local cache_dir = vim.fn.stdpath("data")
local project_name = vim.fn.fnamemodify(workspace_path, ":t")
local project_dir = cache_dir .. "/myshada/" .. project_name
if vim.fn.isdirectory(project_dir) == 0 then
    vim.fn.mkdir(project_dir, "p")
end
local shadafile = project_dir .. "/" .. vim.fn.sha256(workspace_path):sub(1, 8) .. ".shada"
vim.opt.shadafile = shadafile
-- local opts = { noremap = true, silent = true, desc = "Jump to Mark" }
-- vim.keymap.set("n", "<leader>sm", function()
--     require("fzf-lua").marks({ cwd = project_dir })
-- end, opts)
