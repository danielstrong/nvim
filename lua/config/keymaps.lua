-- ~/.local/share/nvim/lazy/LazyVim/lua/lazyvim
-- ~/.local/share/nvim/lazy/LazyVim/lua/lazyvim/config/keymaps.lua
-- "n"    Normal
-- "s"    Select
-- "x"    Visual
-- "o"    Operator-pending
-- "i"    Insert
-- "c"    Command-line
-- "t"    Terminal
-- ""     Normal, Visual, Select, Operator-pending
-- "v"    Visual and Select
-- "m"    Insert and Command-line
-- "l"    Insert, Command-line, Lang-Arg

local map = vim.keymap.set
local tabs_windows_buffers_close = require("custom-utils.tabs_windows_buffers_close")
local clue_toggle = require("custom-utils.clue_toggle")

-- Runs an ex command and echoes it at the bottom of the screen, so the
-- keymap makes it obvious what just ran.
local function cmd_echo(command, text)
    return function()
        vim.cmd(command)
        vim.api.nvim_echo({ { text, "None" } }, false, {})
    end
end

-- remove bindings created by lazyvim
pcall(vim.keymap.del, { "n" }, "grn") -- disable default lsp reference jumps
pcall(vim.keymap.del, { "n" }, "grx") -- disable default lsp reference jumps
pcall(vim.keymap.del, { "n" }, "grr") -- disable default lsp reference jumps
pcall(vim.keymap.del, { "n" }, "gri") -- disable default lsp reference jumps
pcall(vim.keymap.del, { "n" }, "grt") -- disable default lsp reference jumps
pcall(vim.keymap.del, { "n", "x" }, "gra") -- disable default lsp reference jumps
-- pcall(vim.keymap.del, { "n", "x" }, "<Down>") -- lazyvim maps to gj; restore real-line movement
-- pcall(vim.keymap.del, { "n", "x" }, "<Up>") -- lazyvim maps to gk; restore real-line movement
-- vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
-- vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set("n", "j", function()
    if vim.v.count == 0 then
        vim.cmd("normal! gj")
    else
        vim.cmd("normal! " .. vim.v.count .. "j")
    end
end, { silent = true })

vim.keymap.set("n", "k", function()
    if vim.v.count == 0 then
        vim.cmd("normal! gk")
    else
        vim.cmd("normal! " .. vim.v.count .. "k")
    end
end, { silent = true })
vim.keymap.set("n", "<Down>", function()
    if vim.v.count == 0 then
        vim.cmd("normal! gj")
    else
        vim.cmd("normal! " .. vim.v.count .. "j")
    end
end, { silent = true })

vim.keymap.set("n", "<Up>", function()
    if vim.v.count == 0 then
        vim.cmd("normal! gk")
    else
        vim.cmd("normal! " .. vim.v.count .. "k")
    end
end, { silent = true })
-- make up and down visualy go up and down when wrapping, pumvisible() == 1 checks to see if in pop up menu to navigate menu instead
vim.keymap.set("i", "<Down>", function()
    return vim.fn.pumvisible() == 1 and "<C-n>" or "<Cmd>normal! gj<CR>"
end, { expr = true, silent = true })

vim.keymap.set("i", "<Up>", function()
    return vim.fn.pumvisible() == 1 and "<C-p>" or "<Cmd>normal! gk<CR>"
end, { expr = true, silent = true })
-- remove built in neovim bindings
-- map("n", "gh", "<nop>") -- disable select mode -- not disabling this because it conflicts with clue ensure
map("n", "gH", "<nop>") -- disable select mode
map("n", "g<C-h>", "<nop>") -- disable select mode
map("n", "gs", "<nop>") -- disable sleep
map("n", "<C-t>", "<nop>") -- disable sleep
map("n", "=zj", "<cmd>%!jq .<CR>", { noremap = true, desc = "Format JSON with jq" })
map("n", "=zg", "mggg=G'g", { noremap = true, desc = "Format File with =" })

-- Search and Replace
-- to use: yank the replacement text, search the target text, then use this keymap
map("n", "<localleader>r/", ":%s//<C-r>//gc<left><left><left>", { noremap = true, desc = "Find and replace search" })

-- Incremental Rename
-- to use: put cursor over target word, use this keymap, then type in replacement text
map("n", "<localleader>rn", '"hyiw:%s!<C-r>h!!gc<left><left><left><C-r>h', { noremap = true, desc = "Find and replace word incremental" })
map("n", "<localleader>rN", '"hyiw:cfdo %s!<C-r>h!!gc<left><left><left><C-r>h', { noremap = true, desc = "Find and replace word incremental (quickfix)" })
-- to use: visually select the target word, use this keymap, the type in replacement text
map("x", "<localleader>rn", '"hy:%s!<C-r>h!!gc<left><left><left><C-r>h', { noremap = true, desc = "Find and replace visually incremental" })
map("x", "<localleader>rN", '"hy:cfdo %s!<C-r>h!!gc<left><left><left><C-r>h', { noremap = true, desc = "Find and replace visually incremental (quickfix)" })
--
-- Rename All
-- to use: put cursor over target word, use this keymap, then type in replacement text
map("n", "<localleader>ra", '"hyiw:%s!<C-r>h!!g<left><left><C-r>h', { noremap = true, desc = "Find and replace word all" })
map("n", "<localleader>rA", '"hyiw:cfdo %s!<C-r>h!!g<left><left><C-r>h', { noremap = true, desc = "Find and replace word all (quickfix)" })
-- to use: visually select the target word, use this keymap, the type in replacement text
map("x", "<localleader>ra", '"hy:%s!<C-r>h!!g<left><left><C-r>h', { noremap = true, desc = "Find and replace visually all" })
map("x", "<localleader>rA", '"hy:cfdo %s!<C-r>h!!g<left><left><C-r>h', { noremap = true, desc = "Find and replace visually all (quickfix)" })

map("n", "#", "gcc", { remap = true, desc = "Toggle line comment" })
map("x", "#", "gc", { remap = true, desc = "Toggle comment" })

map({ "n", "x" }, "x", '"_x')
map({ "n", "x" }, "X", '"_X')
map({ "n", "x" }, "<localleader><localleader>v", "<C-v>", { desc = "Enter visual block mode" })

local function window_map(keys, rhs, opts)
    opts = vim.tbl_extend("force", opts or {}, { remap = false })
    map({ "n", "x" }, "<localleader>w" .. keys, rhs, opts)
    map({ "n", "x" }, "<C-w>" .. keys, rhs, opts)
end

window_map("t", "<cmd>tab split<cr>", { desc = "Split Window to Tab" })
window_map("S", "<C-W>v", { desc = "Split Window Right" })
window_map("c", "<C-W>c", { desc = "Close Window" })
window_map("x", tabs_windows_buffers_close.real_quit_window_without_closing_nvim, { desc = "Close Window without closing vim" })
window_map("O", "<C-W>o", { desc = "Only Window" })
window_map("e", "<cmd>wincmd p<CR>", { silent = true, desc = "Previous window split" })
window_map("mn", "<C-W>x", { desc = "Swap current window with next" })
window_map("mr", "<C-W>r", { desc = "Rotate Window" })
window_map("mL", "<C-W>L", { desc = "Move Window Far Right" })
window_map("mH", "<C-W>H", { desc = "Move Window Far Left" })
window_map("mJ", "<C-W>J", { desc = "Move Window Far Bottom" })
window_map("mK", "<C-W>K", { desc = "Move Window Far Top" })

for i = 1, 9 do
    window_map(tostring(i), cmd_echo(i .. "wincmd w", "Focus Window " .. i), { desc = "Focus window " .. i })
    window_map("m" .. i, function()
        require("window-move").window_swap_to(i)
        vim.api.nvim_echo({ { "Move Window to " .. i, "None" } }, false, {})
    end, { desc = "Move window to " .. i })
end

local function tab_map(keys, rhs, opts)
    map({ "n", "x" }, "<localleader>t" .. keys, rhs, opts)
    map({ "n", "x" }, "<C-T>" .. keys, rhs, opts)
end

tab_map("f", function()
    require("custom-utils.snacks_tab_picker").tabs_picker({
        -- preview_mode = "current"
        preview_mode = "concat",
    })
end, { desc = "fuzzy tabs" })
tab_map("n", cmd_echo("tabnew", "New Tab"), { desc = "Tab new" })
tab_map("w", cmd_echo("tab split", "Split Tab"), { desc = "Open current window into new tab" })
tab_map("s", cmd_echo("tab split", "Split Tab"), { desc = "Open current window into new tab" })
tab_map("W", "<C-W>T", { desc = "Break out window into new tab" })
tab_map("<C-t>", "<cmd>pop<cr>", { desc = "Pop Tagstack" })
tab_map("x", "<cmd>tabclose<cr>", { desc = "Tab close" })
tab_map("O", "<cmd>tabonly<cr>", { desc = "Kill other tabs" })
tab_map("e", "<cmd>tabnext #<cr>", { desc = "Navigate tab to last accessed" })
tab_map("[", "<cmd>tabprev<cr>", { desc = "Navigate tab to left" })
tab_map("]", "<cmd>tabnext<cr>", { desc = "Navigate tab to right" })
tab_map("h", "<cmd>tabprev<cr>", { desc = "Navigate tab to left" })
tab_map("l", "<cmd>tabnext<cr>", { desc = "Navigate tab to right" })
for i = 1, 9 do
    tab_map(tostring(i), "<cmd>" .. i .. "tabnext<cr>", { desc = "Navigate to tab " .. i })
end
tab_map("0", "<cmd>tabfirst<cr>", { desc = "Navigate tab first" })
tab_map("$", "<cmd>tablast<cr>", { desc = "Navigate tab last" })
tab_map("m[", "<cmd>-tabmove<cr>", { desc = "Move tab to left" })
tab_map("m]", "<cmd>+tabmove<cr>", { desc = "Move tab to right" })
tab_map("mh", "<cmd>-tabmove<cr>", { desc = "Move tab to left" })
tab_map("ml", "<cmd>+tabmove<cr>", { desc = "Move tab to right" })
for i = 1, 9 do
    tab_map("m" .. i, function()
        local current = vim.fn.tabpagenr()
        if i == current then
            return
        end
        vim.cmd("tabmove " .. (i < current and (i - 1) or i))
    end, { desc = "Move tab to " .. i })
end
tab_map("m0", "<cmd>tabmove 0<cr>", { desc = "Move tab to first" })
tab_map("m$", "<cmd>tabmove $<cr>", { desc = "Move tab to end" })
tab_map("m#", "<cmd>tabmove #<cr>", { desc = "Move tab after last accessed" })

tab_map("r", function()
    local current = vim.t.tab_name or ""
    vim.ui.input({ prompt = "Tab name: ", default = current }, function(name)
        if name == nil then
            return
        end
        vim.t.tab_name = (name ~= "" and name or nil)
        vim.cmd("redrawtabline")
    end)
end, { desc = "Rename tab" })

vim.o.tabline = "%!v:lua.TabLineSplits()"
local function render_tabline(splits)
    local s = ""
    for i = 1, vim.fn.tabpagenr("$") do
        local name = require("custom-utils.tabs_windows_buffers").tab_name(i, { splits = splits })
        local hl = (i == vim.fn.tabpagenr()) and "%#TabLineSel#" or "%#TabLine#"
        s = s .. hl .. "%" .. i .. "T " .. i .. ": " .. name .. " %T"
    end
    return s .. "%#TabLineFill#%T"
end

function _G.TabLine()
    return render_tabline(false)
end

function _G.TabLineSplits()
    return render_tabline(true)
end

local function buffer_map(keys, rhs, opts)
    opts = vim.tbl_extend("force", opts or {}, { remap = false })
    map({ "n", "x" }, "<localleader>b" .. keys, rhs, opts)
    map({ "n", "x" }, "<C-q>" .. keys, rhs, opts)
    map({ "n", "x" }, "<C-a>" .. keys, rhs, opts)
end

buffer_map("x", tabs_windows_buffers_close.real_delete_buffer_without_closing_nvim, { desc = "close buffer" })
buffer_map("o", tabs_windows_buffers_close.delete_unshown_buffers, { desc = "kill unshown buffers" })
buffer_map("O", "<cmd>%bd |e# | bd#<cr>", { desc = "only buffer" })
buffer_map("X", "<cmd>bn | bd #<cr>", { desc = "kill buffer" })
buffer_map("r", "<cmd>e<cr>", { desc = "reload buffer" })
buffer_map("D", tabs_windows_buffers_close.delete_buffer, { desc = "buffer delete" })
buffer_map("d", "<cmd>bd<cr>", { desc = "buffer delete" })
buffer_map("e", "<cmd>b#<cr>", { desc = "switch to last buffer" })
buffer_map("R", tabs_windows_buffers_close.reload_all_buffers, { desc = "reload all buffers" })
buffer_map("k", "<cmd>bprev<cr>", { desc = "Navigate buffer prev" })
buffer_map("j", "<cmd>bnext<cr>", { desc = "Navigate buffer next" })
buffer_map("h", "<cmd>tabprev<cr>", { desc = "Navigate tab to left" })
buffer_map("l", "<cmd>tabnext<cr>", { desc = "Navigate tab to right" })
buffer_map("s", cmd_echo("tab split", "Split Tab"), { desc = "split to tab" })

local buffer_numbers = require("custom-utils.buffer_numbers")

for i = 1, 9 do
    buffer_map(tostring(i), function()
        buffer_numbers.switch_to_buf(i)
    end, { desc = "Switch to buffer " .. i })
    buffer_map("m" .. i, function()
        buffer_numbers.move_current_buf_to(i)
    end, { desc = "Move buffer to slot " .. i })
end

-- config.autocmds always loads before config.keymaps (LazyVim loads both on
-- VeryLazy, autocmds first), so the descs set there run too early to see
-- these mappings. Set them again now that they actually exist.
buffer_numbers.update_clue_descs()

local quit_keys = {
    { "A", tabs_windows_buffers_close.quit_clear_agent_comments, "save quit agent file" },
    { "Q", "<cmd>q<cr>", "quit window" },
    { "R", "<cmd>restart<cr>", "restart" },
    { "E", "<cmd>AutoSession delete<CR><cmd>restart<cr>", "restart clear session" },
    { "D", "<cmd>AutoSession disable<CR><cmd>qa<cr>", "quit all no session save" },
    { "F", "<cmd>AutoSession delete<CR><cmd>qa<cr>", "quit all clear session" },
    { "Z", "<cmd>x<cr>", "save quit file" },
    { "X", tabs_windows_buffers_close.real_quit_window, "quit window" },
    { "C", "<cmd>qa<cr>", "quit all" },
    { "V", "<cmd>wqa<cr>", "save quit all" },
}

for _, key in ipairs(quit_keys) do
    local suffix, rhs, desc = key[1], key[2], key[3]
    map({ "n", "x" }, "Z" .. suffix, rhs, { desc = desc })
    map({ "n", "x" }, "<localleader>Z" .. suffix, rhs, { desc = desc })
end

map({ "n", "x" }, "<localleader>x", tabs_windows_buffers_close.real_quit_window_without_closing_nvim, { desc = "Close Window" })
map({ "n", "x" }, "<localleader>X", "<cmd>qa<cr>", { desc = "quit all save session" })

map({ "n", "x" }, "<localleader>s", "<cmd>w<cr>", { desc = "Save Buffer" })
map({ "n", "x" }, "<localleader>S", "<cmd>wa<cr>", { desc = "Save All Buffers" })
map({ "n", "x" }, "<localleader>Ws", "<cmd>w<cr>", { desc = "Save Buffer" })
map({ "n", "x" }, "<localleader>WS", "<cmd>wa<cr>", { desc = "Save All Buffers" })
map({ "n", "x" }, "<localleader>We", "<cmd>noautocmd w<cr>", { desc = "save buffer no format" })
map({ "n", "x" }, "<localleader>WE", "<cmd>noautocmd wa<cr>", { desc = "save all files no format" })

map({ "n", "x" }, "<localleader>Nn", "<cmd>messages<cr>", { desc = "Messages" })
map({ "n", "x" }, '<localleader>N"', "<cmd>registers<cr>", { desc = "Registers" })
map({ "n", "x" }, "<localleader>Nj", "<cmd>jumps<cr>", { desc = "Jumps" })
map({ "n", "x" }, "<localleader>N'", "<cmd>marks<cr>", { desc = "Marks" })

-- map("n", "<localleader>D", "<cmd>Ex<cr>", { desc = "Explore" })
-- map("n", "<localleader>d", "<cmd>Lexplore<cr>", { desc = "Explore Bar" })

-- map("n", "<C-j>", "<cmd>m +1<CR>", { desc = "Move line down" })
-- map("n", "<C-k>", "<cmd>m -2<CR>", { desc = "Move line up" })
-- map("i", "<C-j>", "<Esc><cmd>m +1<CR>gi", { desc = "Move line down" })
-- map("i", "<C-k>", "<Esc><cmd>m -2<CR>gi", { desc = "Move line up" })

map("n", "<C-down>", "<cmd>m +1<CR>", { desc = "Move line down" })
map("n", "<C-up>", "<cmd>m -2<CR>", { desc = "Move line up" })
map("i", "<C-down>", "<Esc><cmd>m +1<CR>gi", { desc = "Move line down" })
map("i", "<C-up>", "<Esc><cmd>m -2<CR>gi", { desc = "Move line up" })

map("n", "<CR>", "O<Esc>j", { desc = "Insert blank line above" })
map("x", "<CR>", "y", { desc = "Yank selection" })
-- map("x", "<localleader>p", '"_dP', { desc = "Paste without yank" })

-- Paste forced characterwise (inline).
-- Useful after a linewise yank (yy / Vy) when you want the text inline instead of on its own line.
local function paste_charwise(after)
    local lines = vim.fn.getreg('"', 1, true)
    if #lines == 0 then
        return
    end
    if vim.fn.getregtype('"') == "V" then
        table.insert(lines, "")
    end
    vim.api.nvim_put(lines, "c", after, true)
end

map("n", "zhp", function()
    paste_charwise(true)
end, { desc = "Paste characterwise inline" })

map("n", "zhP", function()
    paste_charwise(false)
end, { desc = "Paste before characterwise inline" })
map("n", "zlp", "<cmd>pu<cr>", { desc = "Paste linewise" })
map("n", "zlP", "<cmd>pu!<cr>", { desc = "Paste linewise" })

map({ "n", "v", "o" }, "<Home>", "^", { remap = true, desc = "Go to beginning of line" })
-- map("n", "<Home>", function()
--     local cur_col = vim.fn.col(".")
--     vim.cmd("normal! ^")
--     local first_non_blank_col = vim.fn.col(".")
--
--     if cur_col == first_non_blank_col then
--         vim.cmd("normal! 0")
--     end
-- end, { desc = "Go to beginning of line (smart home)" })

map({ "n", "x", "o" }, "S", "s$", { remap = true, desc = "Stamp to end of line" })

-- map("n", "yiy", "my^vg_y`y", { desc = "Yank trimmed line (characterwise)" })
map({ "x", "o" }, "iy", function()
    vim.cmd("normal! ^")
    vim.cmd("normal! v")
    vim.cmd("normal! g_")
end, { desc = "Text object: trimmed line content" })

map({ "x", "o" }, "ay", function()
    vim.cmd("normal! 0")
    vim.cmd("normal! v")
    vim.cmd("normal! g_")
end, { desc = "Text object: full line content (characterwise, no newline)" })

map({ "x", "o" }, "ae", function()
    vim.cmd("normal! ggVG")
end, { desc = "Text object: entire file" })

map({ "x", "o" }, "ie", function()
    local first = vim.fn.nextnonblank(1)
    local last = vim.fn.prevnonblank(vim.fn.line("$"))
    if first == 0 or last == 0 then
        return
    end
    vim.fn.cursor(first, 1)
    vim.cmd("normal! V")
    vim.fn.cursor(last, 1)
end, { desc = "Text object: entire file (trimmed)" })

map("n", "<Space>", "i<Space><ESC>l", { desc = "Insert space" })
map("n", "<BS>", "i<BS><Esc>l", { desc = "Delete character before cursor" })
-- map("i", "<Insert>", "<Esc><Right>", { desc = "Exit insert mode (disable replace)" })

-- map("n", "<localleader>c", "<cmd>let @+ = fnamemodify(expand('%'), ':.')<CR><cmd>echo 'Copied: ' . fnamemodify(expand('%'), ':.')<CR>", { desc = "copy relative path" })
-- map("n", "<localleader>C", "<cmd>let @+ = expand('%:p')<CR><cmd>echo 'Copied: ' . expand('%:p')<CR>", { desc = "copy absolute path" })

local function line_suffix()
    local line1 = vim.fn.line("v")
    local line2 = vim.fn.line(".")
    local lo = math.min(line1, line2)
    local hi = math.max(line1, line2)
    local bufnr = vim.api.nvim_get_current_buf()
    local ns = vim.api.nvim_create_namespace("yank_path_flash")
    for lnum = lo - 1, hi - 1 do
        vim.api.nvim_buf_set_extmark(bufnr, ns, lnum, 0, { end_row = lnum + 1, hl_group = "DiffAdd", hl_eol = true })
    end
    vim.defer_fn(function()
        vim.api.nvim_buf_clear_namespace(bufnr, ns, 0, -1)
    end, 250)
    if line1 == line2 then
        return ":" .. line2
    else
        return ":" .. lo .. "-" .. hi
    end
end

local function copy_to_clipboard(text)
    vim.fn.setreg("+", text)
    vim.notify("Copied: " .. text)
end

local function copy_rel_path_to_clipboard()
    copy_to_clipboard(vim.fn.fnamemodify(vim.fn.expand("%"), ":."))
end

local function copy_rel_path_with_line_numbers_to_clipboard()
    copy_to_clipboard(vim.fn.fnamemodify(vim.fn.expand("%"), ":.") .. line_suffix())
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
end

local function copy_abs_path_to_clipboard()
    copy_to_clipboard(vim.fn.expand("%:p"))
end

local function copy_abs_path_with_line_numbers_to_clipboard()
    copy_to_clipboard(vim.fn.expand("%:p") .. line_suffix())
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
end

-- map("n", "<localleader>c", copy_rel_path_to_clipboard, { desc = "copy relative path" })
-- map("x", "<localleader>c", copy_rel_path_with_line_numbers_to_clipboard, { desc = "copy relative path with line number" })
-- map({ "n", "x" }, "<localleader>vc", copy_rel_path_with_line_numbers_to_clipboard, { desc = "copy relative path with line number" })
map("n", "<localleader>y", copy_rel_path_to_clipboard, { desc = "copy relative path" })
map("x", "<localleader>y", copy_rel_path_with_line_numbers_to_clipboard, { desc = "copy relative path with line number" })

-- map("n", "<localleader>C", copy_abs_path_to_clipboard, { desc = "copy absolute path" })
-- map("x", "<localleader>C", copy_abs_path_with_line_numbers_to_clipboard, { desc = "copy absolute path with line number" })
-- map({ "n", "x" }, "<localleader>vC", copy_abs_path_with_line_numbers_to_clipboard, { desc = "copy absolute path with line number" })
map("n", "<localleader>Y", copy_abs_path_to_clipboard, { desc = "copy absolute path" })
map("x", "<localleader>Y", copy_abs_path_with_line_numbers_to_clipboard, { desc = "copy absolute path with line number" })

map("n", "cr0", '"_ciw0<Esc>', { desc = "Replace word with 0" })
map("n", "cr1", '"_ciw1<Esc>', { desc = "Replace word with 1" })
map("n", "crO", '"_ciwoff<Esc>', { desc = "Replace word with off" })
map("n", "cr`", '"_ciw0<Esc>', { desc = "Replace word with 0" })
map("n", "cre", '"_ciwerror<Esc>', { desc = "Replace word with error" })
map("n", "crf", '"_ciwfalse<Esc>', { desc = "Replace word with false" })
map("n", "crn", '"_ciwnull<Esc>', { desc = "Replace word with null" })
map("n", "cro", '"_ciwon<Esc>', { desc = "Replace word with on" })
map("n", "crt", '"_ciwtrue<Esc>', { nowait = true, noremap = true, desc = "Replace word with true" })
map("n", "cru", '"_ciwundefined<Esc>', { desc = "Replace word with undefined" })
map("n", "crw", '"_ciwwarn<Esc>', { desc = "Replace word with warn" })

map("n", "<localleader>nQ", function()
    vim.diagnostic.setqflist({ open = false })
    local count = #vim.fn.getqflist()
    vim.notify(count .. " diagnostics in quickfix", vim.log.levels.INFO)
end, { desc = "Diagnostics to Quickfix" })
map("n", "<localleader>nq", function()
    local qf_open = false
    for _, win in ipairs(vim.fn.getwininfo()) do
        if win.quickfix == 1 then
            qf_open = true
            break
        end
    end
    vim.cmd(qf_open and "cclose" or "copen")
end, { desc = "Toggle Quickfix" })

map("n", "<localleader>nw", function()
    local ll_open = false
    for _, win in ipairs(vim.fn.getwininfo()) do
        if win.loclist == 1 then
            ll_open = true
            break
        end
    end
    vim.cmd(ll_open and "lclose" or "lopen")
end, { desc = "Toggle Quickfix" })
map("n", "<localleader>kC", vim.diagnostic.open_float, { desc = "Line Diagnostics" })
map("n", "L", function()
    local bufnr, win = vim.diagnostic.open_float()
    if bufnr and win then
        local function closer_diag_hover()
            if vim.api.nvim_win_is_valid(win) then
                vim.api.nvim_win_close(win, true)
            end
        end
        vim.keymap.set("n", "<Esc>", closer_diag_hover, { buffer = bufnr, nowait = true, desc = "Close Line Diagnostics" })
        vim.keymap.set("n", "L", closer_diag_hover, { buffer = bufnr, nowait = true, desc = "Close Line Diagnostics" })
        vim.keymap.set("n", "H", closer_diag_hover, { buffer = bufnr, nowait = true, desc = "Close Line Diagnostics" })
        vim.keymap.set("n", "K", closer_diag_hover, { buffer = bufnr, nowait = true, desc = "Close Line Diagnostics" })
        vim.keymap.set("n", "gK", closer_diag_hover, { buffer = bufnr, nowait = true, desc = "Close Line Diagnostics" })
    end
end, { desc = "Line Diagnostics" })

local function close_floating_previews()
    -- closes previews opened with vim.diagnostic.open_float, vim.lsp.buf.hover, and vim.lsp.buf.signature_help
    local float_win = vim.b[0].lsp_floating_preview
    if float_win and vim.api.nvim_win_is_valid(float_win) then
        vim.schedule(function()
            if vim.api.nvim_win_is_valid(float_win) then
                vim.api.nvim_win_close(float_win, true)
            end
        end)
        return true
        -- return ""
    end
    return false
end

map({ "i", "n", "s" }, "<esc>", function()
    close_floating_previews()
    vim.cmd("noh")
    LazyVim.cmp.actions.snippet_stop()
    return "<esc>"
end, { expr = true, desc = "Escape and Clear hlsearch" })

map("n", "<localleader>kc", function()
    local diags = vim.diagnostic.get(0, { lnum = vim.fn.line(".") - 1 })
    if #diags == 0 then
        vim.notify("No diagnostics on this line", vim.log.levels.INFO)
        return
    end
    local messages = {}
    for i, d in ipairs(diags) do
        local suffix = d.code and (" [" .. d.code .. "]") or ""
        local line = d.message .. suffix
        if #diags > 1 then
            line = i .. ". " .. line
        end
        messages[i] = line
    end
    local text = table.concat(messages, "\n")
    vim.fn.setreg("+", text)
    local preview = #messages > 1 and (messages[1] .. " …") or text
    vim.notify("Copied: " .. preview, vim.log.levels.INFO)
end, { desc = "Copy Line Diagnostics" })

map("n", "<localleader>fB", function()
    Snacks.picker.buffers()
end, { desc = "Buffers" })
map("n", "<localleader>ae", function()
    vim.cmd("write")
    local file = vim.api.nvim_buf_get_name(0)
    if file == "" then
        vim.notify("No file in current buffer", vim.log.levels.WARN)
        return
    end
    local q = vim.fn.shellescape(file)
    Snacks.terminal({ "sh", "-c", "chmod +x " .. q .. " && " .. q })
end, { desc = "Execute file as script" })

map("n", "<localleader>gG", function()
    Snacks.lazygit()
end, { desc = "Lazygit" })
map("n", "<localleader>gg", function()
    Snacks.terminal("gitui")
end, { desc = "GitUI" })

vim.keymap.set("n", "<localleader>ne", function()
    require("custom-utils.clue_triggers").ensure()
end)

clue_toggle.toggle_map({ "<localleader>uk" }, {
    name = "Diagnostics",
    get = function()
        return vim.diagnostic.is_enabled()
    end,
    set = function(state)
        vim.diagnostic.enable(state)
    end,
})

clue_toggle.toggle_map({ "<localleader>uL" }, {
    name = "Diagnostic Virtual Text",
    get = function()
        return vim.diagnostic.config().virtual_text ~= false
    end,
    set = function(state)
        vim.diagnostic.config({ virtual_text = state })
    end,
})

clue_toggle.toggle_map({ "<localleader>ul" }, {
    name = "ESLint",
    get = function()
        return #vim.lsp.get_clients({ name = "eslint", bufnr = 0 }) > 0
    end,
    set = function(state)
        if state then
            vim.cmd("LspStart eslint")
        else
            for _, client in ipairs(vim.lsp.get_clients({ name = "eslint", bufnr = 0 })) do
                client:stop()
            end
        end
    end,
})

clue_toggle.toggle_map({ "<localleader>ur" }, {
    name = "Codelens",
    get = function()
        return vim.lsp.codelens.is_enabled()
    end,
    set = function(state)
        vim.lsp.codelens.enable(state)
    end,
})

clue_toggle.toggle_map({ "<localleader>uw" }, {
    name = "Word Wrap",
    get = function()
        return vim.wo.wrap
    end,
    set = function(state)
        vim.wo.wrap = state
    end,
})

clue_toggle.toggle_map({ "<localleader>us" }, {
    name = "Spelling",
    get = function()
        return vim.wo.spell
    end,
    set = function(state)
        vim.wo.spell = state
    end,
})

clue_toggle.toggle_map({ "<localleader>uW" }, {
    name = "Smooth Scroll",
    get = function()
        return vim.wo.smoothscroll == true
    end,
    set = function(state)
        vim.wo.smoothscroll = state and true or false
    end,
})

clue_toggle.toggle_map({ "<localleader>ua" }, {
    name = "Animations",
    get = function()
        return Snacks.scroll.enabled
    end,
    set = function(state)
        if state then
            Snacks.scroll.enable()
            vim.g.snacks_animate = true
        else
            Snacks.scroll.disable()
            vim.g.snacks_animate = false
        end
    end,
})

clue_toggle.toggle_map({ "<localleader>ut" }, {
    name = "Show Tabs",
    get = function()
        return vim.o.showtabline == 1
    end,
    set = function(state)
        vim.o.showtabline = state and 1 or 0
    end,
})

clue_toggle.toggle_map({ "<localleader>uf" }, {
    name = "Force Statusline",
    get = function()
        return vim.o.laststatus == 2
    end,
    set = function(state)
        vim.o.laststatus = state and 2 or 1
    end,
})

clue_toggle.toggle_map({ "<localleader>ug" }, {
    name = "Show Cmd",
    get = function()
        return vim.o.cmdheight == 1
    end,
    set = function(state)
        vim.o.cmdheight = state and 1 or 0
    end,
})

clue_toggle.toggle_map({ "<localleader>uF" }, {
    name = "Toggle Bigfile",
    get = function()
        return vim.bo.filetype == "bigfile"
    end,
    set = function(state)
        local buf = vim.api.nvim_get_current_buf()
        if state then
            vim.b[buf].bigfile_original_filetype = vim.bo[buf].filetype
            vim.bo[buf].filetype = "bigfile"
        else
            local original_ft = vim.b[buf].bigfile_original_filetype
            if original_ft == nil then
                original_ft = vim.filetype.match({ buf = buf }) or ""
            end

            vim.opt_local.foldmethod = nil
            vim.opt_local.statuscolumn = nil
            vim.opt_local.conceallevel = nil
            vim.b[buf].completion = nil
            vim.b[buf].minianimate_disable = nil
            vim.b[buf].minihipatterns_disable = nil
            vim.b[buf].bigfile_original_filetype = nil

            vim.bo[buf].filetype = original_ft
        end
    end,
})

clue_toggle.toggle_map({ "<localleader>uc" }, {
    name = "Mouse",
    get = function()
        return vim.wo.number or vim.wo.relativenumber
    end,
    set = function(state)
        if vim.g.original_signcolumn == nil then
            vim.g.original_signcolumn = vim.wo.signcolumn
            vim.g.original_relativenumber = vim.wo.relativenumber
        end

        if state then
            vim.wo.number = true
            vim.wo.relativenumber = vim.g.original_relativenumber
            vim.o.mouse = "a"
            vim.wo.signcolumn = vim.g.original_signcolumn
        else
            vim.wo.number = false
            vim.wo.relativenumber = false
            vim.wo.signcolumn = "no"
            vim.o.mouse = ""
        end
    end,
})

--
local zoom_opts = {
    name = "Zoom Mode",
    get = function()
        return Snacks.zen.win and Snacks.zen.win:valid() or false
    end,
    set = function(state)
        if state then
            Snacks.zen.zoom()
        elseif Snacks.zen.win then
            Snacks.zen.win:close()
        end
    end,
}
clue_toggle.toggle_map({ "<localleader>wz" }, zoom_opts)
clue_toggle.toggle_map({ "<localleader>uZ" }, zoom_opts)
clue_toggle.toggle_map({ "<C-w>z" }, zoom_opts)

clue_toggle.toggle_map({ "<localleader>uz" }, {
    name = "Zen Mode",
    get = function()
        return Snacks.zen.win and Snacks.zen.win:valid() or false
    end,
    set = function(state)
        if state then
            Snacks.zen()
        elseif Snacks.zen.win then
            Snacks.zen.win:close()
        end
    end,
})

clue_toggle.toggle_map({ "<leader>pp" }, {
    name = "Profiler",
    get = function()
        return Snacks.profiler.running()
    end,
    set = function(state)
        if state then
            Snacks.profiler.start()
        else
            Snacks.profiler.stop()
        end
    end,
})

clue_toggle.toggle_map({ "<leader>ph" }, {
    name = "Profiler Highlights",
    get = function()
        return Snacks.profiler.ui.enabled
    end,
    set = function(state)
        if state then
            Snacks.profiler.ui.show()
        else
            Snacks.profiler.ui.hide()
        end
    end,
})
map({ "n" }, "<leader>ps", function()
    Snacks.profiler.scratch()
end, { desc = "Profiler Scratch Bufer" })

do
    local rm = require("nvim-treesitter-textobjects.repeatable_move")

    -- ; / , repeat whichever move (bracket motion or f/F/t/T) ran last.
    map({ "n", "x", "o" }, ";", rm.repeat_last_move_next, { desc = "Repeat last move" })
    map({ "n", "x", "o" }, ",", rm.repeat_last_move_previous, { desc = "Repeat last move (opposite)" })

    -- f/F/t/T record themselves as the last move, then native char-search.
    map({ "n", "x", "o" }, "f", rm.builtin_f_expr, { expr = true, desc = "Find char forward" })
    map({ "n", "x", "o" }, "F", rm.builtin_F_expr, { expr = true, desc = "Find char backward" })
    map({ "n", "x", "o" }, "t", rm.builtin_t_expr, { expr = true, desc = "Till char forward" })
    map({ "n", "x", "o" }, "T", rm.builtin_T_expr, { expr = true, desc = "Till char backward" })

    -- diagnostic
    local diagnostic_goto = function(next, severity)
        return function()
            vim.diagnostic.jump({
                count = (next and 1 or -1) * vim.v.count1,
                severity = severity and vim.diagnostic.severity[severity] or nil,
                float = true,
            })
        end
    end

    local repeat_move = require("repeatable_move")
    local repeatable_next_diag, repeatable_prev_diag = repeat_move.make_repeatable_move_pair(diagnostic_goto(true), diagnostic_goto(false))
    local repeatable_next_diag_error, repeatable_prev_diag_error = repeat_move.make_repeatable_move_pair(diagnostic_goto(true, "ERROR"), diagnostic_goto(false, "ERROR"))
    local repeatable_next_diag_warn, repeatable_prev_diag_warn = repeat_move.make_repeatable_move_pair(diagnostic_goto(true, "WARN"), diagnostic_goto(false, "WARN"))

    map({ "n", "x", "o" }, "]d", repeatable_next_diag, { desc = "Next Diagnostic" })
    map({ "n", "x", "o" }, "[d", repeatable_prev_diag, { desc = "Prev Diagnostic" })
    map({ "n", "x", "o" }, "]e", repeatable_next_diag_error, { desc = "Next Error" })
    map({ "n", "x", "o" }, "[e", repeatable_prev_diag_error, { desc = "Prev Error" })
    map({ "n", "x", "o" }, "]w", repeatable_next_diag_warn, { desc = "Next Warning" })
    map({ "n", "x", "o" }, "[w", repeatable_prev_diag_warn, { desc = "Prev Warning" })

    local function resolve_map_fn(lhs)
        local m = vim.fn.maparg(lhs, "n", false, true)
        if type(m) == "table" and m.callback then
            return m.callback
        elseif type(m) == "table" and m.rhs and m.rhs ~= "" then
            local keys = vim.api.nvim_replace_termcodes(m.rhs, true, true, true)
            local mode = m.noremap == 1 and "n" or "m"
            return function()
                vim.api.nvim_feedkeys(keys, mode, false)
            end
        end
        local keys = vim.api.nvim_replace_termcodes(lhs, true, true, true)
        return function()
            vim.api.nvim_feedkeys(keys, "n", false)
        end
    end
    local function map_desc(lhs)
        local m = vim.fn.maparg(lhs, "n", false, true)
        return type(m) == "table" and m.desc or nil
    end
    local function map_modes(lhs)
        local modes = {}
        for _, mode in ipairs({ "n", "x", "o" }) do
            local m = vim.fn.maparg(lhs, mode, false, true)
            if type(m) == "table" and next(m) ~= nil then
                table.insert(modes, mode)
            end
        end
        return #modes > 0 and modes or { "n" }
    end

    local function make_mappings_repeatable(next_keymap, prev_keymap)
        local repeatable_next_qf, repeatable_prev_qf = repeat_move.make_repeatable_move_pair(resolve_map_fn(next_keymap), resolve_map_fn(prev_keymap))
        map(map_modes(next_keymap), next_keymap, repeatable_next_qf, { desc = map_desc(next_keymap) })
        map(map_modes(prev_keymap), prev_keymap, repeatable_prev_qf, { desc = map_desc(prev_keymap) })
    end
    local function make_bracket_mappings_repeatable(nextprev_keymap)
        make_mappings_repeatable("]" .. nextprev_keymap, "[" .. nextprev_keymap)
    end
    make_bracket_mappings_repeatable("L")
    make_bracket_mappings_repeatable("M")
    make_bracket_mappings_repeatable("Q")
    make_bracket_mappings_repeatable("T")
    make_bracket_mappings_repeatable("b")
    make_bracket_mappings_repeatable("l")
    make_bracket_mappings_repeatable("m")
    make_bracket_mappings_repeatable("s")
    make_bracket_mappings_repeatable("t")
    make_mappings_repeatable("gt", "gT")

    local function qf_next()
        local ok = pcall(vim.cmd.cnext)
        if not ok then
            local ok2 = pcall(vim.cmd, "cc 1")
            if not ok2 then
                vim.notify("No quickfix list errors", vim.log.levels.ERROR)
            end
        end
    end
    local function qf_prev()
        local ok = pcall(vim.cmd.cprev)
        if not ok then
            local ok2 = pcall(vim.cmd, "cc 1")
            if not ok2 then
                vim.notify("No quickfix list errors", vim.log.levels.ERROR)
            end
        end
    end
    local repeatable_qf_next, repeatable_qf_prev = repeat_move.make_repeatable_move_pair(qf_next, qf_prev)

    map({ "n", "x", "o" }, "[q", repeatable_qf_prev, { desc = "Previous Quickfix Item" })
    map({ "n", "x", "o" }, "]q", repeatable_qf_next, { desc = "Next Quickfix Item" })
end
