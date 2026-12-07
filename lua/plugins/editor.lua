return {
    {
        "stevearc/quicker.nvim",
        enabled = false,
        ft = "qf",
        ---@module "quicker"
        ---@type quicker.SetupOptions
        opts = {},
        keys = {
            {
                "<localleader>kq",
                function()
                    require("quicker").toggle()
                end,
                desc = "Toggle quicker quickfix",
            },
            {
                "<localleader>kw",
                function()
                    require("quicker").toggle({ loclist = true })
                end,
                desc = "Toggle quicker loclist",
            },
            -- {
            --     ">",
            --     function()
            --         require("quicker").expand({ before = 2, after = 2, add_to_existing = true })
            --     end,
            --     desc = "Expand quickfix context",
            -- },
            -- {
            --     "<",
            --     function()
            --         require("quicker").collapse()
            --     end,
            --     desc = "Collapse quickfix context",
            -- },
        },
    },
    {
        "Darazaki/indent-o-matic",
        opts = {
            max_lines = 2048,
            standard_widths = { 2, 4 },
            skip_multiline = false, -- Skip multi-line comments and strings (more accurate detection but less performant)
        },
    },
    {
        "martindur/zdiff.nvim",
        cmd = "Zdiff",
        -- zdiff no longer takes options or defines mappings (no opts here, or..
        -- lazy.nvim calls the deprecated setup()). Buffer mappings live in a
        -- FileType autocmd; expansion/close/mode switching is in custom-utils.zdiff_buffer.
        init = function()
            vim.api.nvim_create_autocmd("FileType", {
                pattern = "zdiff",
                group = vim.api.nvim_create_augroup("custom_zdiff_keymaps", { clear = true }),
                callback = function(event)
                    -- hooks zdiff's render so this buffer gets staged/unstaged signs
                    require("custom-utils.zdiff_buffer").attach()
                    local function map(lhs, rhs, desc, mode, extra)
                        vim.keymap.set(mode or "n", lhs, rhs, vim.tbl_extend("force", { buffer = event.buf, silent = true, desc = desc }, extra or {}))
                    end
                    -- nowait: don't pause for any longer global mappings starting with these keys
                    map("a", function()
                        require("custom-utils.zdiff_buffer").toggle_stage()
                    end, "Zdiff: toggle stage hunk (whole file on header)", nil, { nowait = true })
                    map("u", function()
                        require("custom-utils.zdiff_buffer").undo()
                    end, "Zdiff: undo last stage/unstage", nil, { nowait = true })
                    map("<C-r>", function()
                        require("custom-utils.zdiff_buffer").redo()
                    end, "Zdiff: redo stage/unstage")
                    map("D", function()
                        require("custom-utils.zdiff_buffer").reset_hunk()
                    end, "Zdiff: reset hunk (whole file on header)", nil, { nowait = true })
                    map("o", "<cmd>ZdiffOpen<cr>", "Zdiff: open source")
                    map("<Tab>", "<cmd>ZdiffToggle<cr>", "Zdiff: toggle file")
                    map("z<Tab>", function()
                        require("custom-utils.zdiff_buffer").toggle_all()
                    end, "Zdiff: expand/collapse all files")
                    map("R", "<cmd>ZdiffRefresh<cr>", "Zdiff: refresh")
                    map("q", function()
                        require("custom-utils.zdiff_buffer").close()
                    end, "Zdiff: close")
                    map("m", function()
                        require("custom-utils.zdiff_buffer").toggle_staged()
                    end, "Zdiff: toggle staged/unstaged")
                    map("M", function()
                        require("custom-utils.zdiff_buffer").show_all()
                    end, "Zdiff: show staged + unstaged (vs HEAD)")
                    map("C", function()
                        require("custom-utils.zdiff_buffer").toggle_colors()
                    end, "Zdiff: toggle simple colors / syntax highlighting", nil, { nowait = true })
                    map("<localleader>y", function()
                        require("custom-utils.zdiff_buffer").yank_location()
                    end, "Zdiff: copy relative path (with lines in visual)", { "n", "x" })
                    map("<localleader>Y", function()
                        require("custom-utils.zdiff_buffer").yank_location({ absolute = true })
                    end, "Zdiff: copy absolute path (with lines in visual)", { "n", "x" })
                    require("custom-utils.clue_triggers").ensure(event.buf)
                end,
            })
        end,
        keys = {
            {
                "<localleader>gF",
                function()
                    require("custom-utils.zdiff_buffer").toggle(nil, { staged = true })
                end,
                desc = "Zdiff (staged)",
            },
            {
                "<localleader>gf",
                function()
                    require("custom-utils.zdiff_buffer").toggle(nil, { unstaged = true })
                end,
                desc = "Zdiff (unstaged)",
            },
            {
                "<localleader>ga",
                function()
                    require("custom-utils.zdiff_buffer").toggle()
                end,
                desc = "Zdiff (vs HEAD)",
            },
            {
                "<localleader>gA",
                function()
                    require("custom-utils.zdiff_buffer").toggle("main")
                end,
                desc = "Zdiff (main)",
            },
        },
    },
    {
        "smnatale/remark.nvim",
        opts = {
            -- open = "vsplit", -- where :RemarkView opens: "vsplit", "split", "tab", "current"
            -- snippets = true, -- include the commented code
            -- signs = true,
            -- sign_text = "▎",
            virtual_text = true, -- the first line of each remark at the end of its code
            github = {
                mode = "copy", -- "run" creates the pending review w/o copy-pasting
                open = false, -- w/ "run", open the PR in the browser to submit the review
            },
        },
        keys = {
            { "<localleader>re", "<cmd>RemarkStart<cr>", desc = "Remark Start", mode = { "n" } },
            { "<localleader>rE", "<cmd>RemarkClear<cr>", desc = "Remark Clear", mode = { "n" } },
            { "<localleader>rs", "<cmd>RemarkComment<cr>", desc = "Remark Comment", mode = { "n", "x" } },
            { "<localleader>rS", "<cmd>RemarkComment!<cr>", desc = "Remark Comment File", mode = { "n" } },
            { "<localleader>rW", "<cmd>RemarkEdit<cr>", desc = "Remark Edit Comment", mode = { "n" } },
            { "<localleader>rx", "<cmd>RemarkDelete<cr>", desc = "Remark Delete Comment", mode = { "n" } },
            { "<localleader>rd", "<cmd>RemarkDone<cr>", desc = "Remark Done", mode = { "n" } },
            { "<localleader>rw", "<cmd>RemarkComments<cr>", desc = "Remark Comments", mode = { "n" } },
            { "<localleader>rf", "<cmd>RemarkView<cr>", desc = "Remark View", mode = { "n" } },
            { "<localleader>ro", "<cmd>RemarkExport clipboard<cr>", desc = "Remark Export clipboard", mode = { "n" } },
            { "<localleader>rO", "<cmd>RemarkExport buffer<cr>", desc = "Remark Export buffer", mode = { "n" } },
            { "<localleader>rj", "<cmd>RemarkExport quickfix<cr>", desc = "Remark Export quickfix", mode = { "n" } },
            { "<localleader>rJ", "<cmd>RemarkExport loclist<cr>", desc = "Remark Export loclist", mode = { "n" } },
            { "<localleader>rk", "<cmd>RemarkExport github<cr>", desc = "Remark Export github", mode = { "n" } },
        },
    },
    {
        "folke/snacks.nvim",
        -- enabled = false,
        -- @type snacks.Config
        opts = {
            zen = {
                enabled = true,
                toggles = {
                    dim = true,
                    git_signs = false,
                    mini_diff_signs = false,
                    -- diagnostics = false,
                    -- inlay_hints = false,
                },
                center = false,
                -- win = {
                -- style = "zen",
                -- backdrop = false,
                -- width = 0, -- full width
                -- },
                zoom = {
                    center = true,
                },
            },
            dashboard = { enabled = false },
            notifier = { enabled = false, top_down = false, style = "minimal", margin = { right = 0 } },
            gh = {},
            indent = { enabled = false },
            scope = { enabled = false },
            scroll = { enabled = false },
            picker = {
                enabled = true,
                ui_select = true,
                -- live = true,
                -- auto_confirm = true, -- Automatically jump if there is only one item
                -- matcher = {
                --     fuzzy = true,
                --     smartcase = true,
                --     filename_bonus = true,
                -- },
                matcher = {
                    fuzzy = true,
                    smartcase = true,
                    filename_bonus = true,
                },
                -- layout = { preset = "vertical", layout = { width = 0.95, height = 0.95 } },

                layouts = {
                    -- https://github.com/folke/snacks.nvim/blob/main/docs/picker.md#sidebar
                    explorer_sidebar = {
                        preset = "sidebar",
                        -- preview = "main",
                        layout = {
                            backdrop = false,
                            width = 40,
                            min_width = 40,
                            height = 0,
                            position = "left",
                            border = "none",
                            box = "vertical",
                            {
                                win = "input",
                                height = 1,
                                border = true,
                                title = "{title} {live} {flags}",
                                title_pos = "center",
                            },
                            { win = "list", border = "none" },
                            { win = "preview", title = "{preview}", height = 0.4, border = "top" },
                        },
                    },
                    explorer_float_left = {
                        preset = "left",
                    },
                    explorer_float_center_vertical = {
                        layout = {
                            backdrop = false,
                            width = 0.99,
                            min_width = 80,
                            height = 0.99,
                            min_height = 30,
                            box = "vertical",
                            border = false,
                            title = "{title} {live} {flags}",
                            title_pos = "center",
                            { win = "input", height = 1, border = true },
                            { win = "list", border = "none" },
                            { win = "preview", title = "{preview}", height = 0.4, border = false },
                        },
                    },
                    explorer_float_center_horizontal = {
                        layout = {
                            box = "horizontal",
                            backdrop = true,
                            width = 0.99,
                            min_width = 120,
                            height = 0.99,
                            {
                                box = "vertical",
                                border = "top", -- border = true
                                title = "{title} {live} {flags}",
                                { win = "input", height = 1, border = "bottom" }, -- border = "bottom"
                                { win = "list", border = "none" },
                            },
                            { win = "preview", title = "{preview}", border = false, width = 0.525 }, -- border = true
                        },
                    },
                    explorer_float_center_dropdown = {
                        layout = {
                            backdrop = false,
                            row = 1,
                            width = 0.99,
                            min_width = 80,
                            height = 0.99,
                            border = "none",
                            box = "vertical",
                            { win = "preview", title = "{preview}", height = 0.4, border = false }, -- border = true
                            {
                                box = "vertical",
                                border = "top", -- border = true
                                title = "{title} {live} {flags}",
                                title_pos = "center",
                                { win = "input", height = 1, border = false }, -- border = "bottom"
                                { win = "list", border = "none" },
                            },
                        },
                    },
                    explorer_float_center = {
                        cycle = true,
                        preset = function()
                            -- return "explorer_float_center_dropdown"
                            -- return vim.o.columns >= 120 and "explorer_float_center_horizontal" or "explorer_float_center_vertical"
                            return vim.o.columns >= 120 and "explorer_float_center_horizontal" or "explorer_float_center_dropdown"
                        end,
                    },
                    stacked = {
                        preset = "vertical",
                        layout = {
                            backdrop = true,
                            width = 0.9,
                            min_width = 80,
                            height = 0.9,
                            min_height = 30,
                            box = "vertical",
                            border = true,
                            title = "{title} {live} {flags}",
                            title_pos = "center",
                            -- { win = "input", height = 1, border = "bottom" },
                            -- { win = "list", border = "none" },
                            -- { win = "preview", title = "{preview}", height = 0.45, border = "top" },
                            { win = "input", height = 1, border = "bottom" },
                            { win = "list", border = "none" },
                            { win = "preview", title = "{preview}", height = 0.45, border = "top" },
                        },
                    },
                    large_preview_vertical = {
                        layout = {
                            backdrop = true,
                            row = 1,
                            width = 0.95,
                            height = 0.93,
                            box = "vertical",
                            border = "rounded",
                            title = "{title} {live} {flags}",
                            -- { win = "input", height = 1, border = "bottom" },
                            -- { win = "list", border = "none" },
                            -- { win = "preview", title = "{preview}", height = 0.75, border = "top" },
                            { win = "input", height = 1, border = "bottom" },
                            { win = "list", border = "none" },
                            { win = "preview", title = "{preview}", height = 0.75, border = "top" },
                        },
                    },
                    large_preview_horizontal = {
                        layout = {
                            box = "horizontal",
                            backdrop = true,
                            row = 1,
                            width = 0.95,
                            min_width = 120,
                            height = 0.93,
                            {
                                box = "vertical",
                                border = true,
                                title = "{title} {live} {flags}",
                                { win = "input", height = 1, border = "bottom" },
                                { win = "list", border = "none" },
                            },
                            { win = "preview", title = "{preview}", border = true, width = 0.5 },
                        },
                    },
                    large_preview = {
                        cycle = true,
                        preset = function()
                            return vim.o.columns >= 120 and "large_preview_horizontal" or "large_preview_vertical"
                        end,
                    },
                },
                layout = {
                    preset = "large_preview",
                },
                sources = {
                    explorer = {
                        -- layout = "explorer_sidebar",
                        -- layout = "explorer_float_left",
                        auto_close = true,
                        hidden = true,
                        ignored = true,
                        actions = {
                            diff = {
                                action = function(picker)
                                    picker:close()
                                    local sel = picker:selected()
                                    if #sel > 0 and sel then
                                        Snacks.notify.info(sel[1].file)
                                        vim.cmd("tabnew " .. sel[1].file)
                                        vim.cmd("vert diffs " .. sel[2].file)
                                        Snacks.notify.info("Diffing " .. sel[1].file .. " against " .. sel[2].file)
                                        return
                                    end

                                    Snacks.notify.info("Select two entries for the diff")
                                end,
                            },
                            diff_in_diffview = {
                                action = function(picker)
                                    picker:close()
                                    local sel = picker:selected()
                                    if #sel >= 2 then
                                        local a, b = sel[1].file, sel[2].file
                                        local diffview = require("diffview")
                                        if vim.fn.isdirectory(a) == 1 and vim.fn.isdirectory(b) == 1 then
                                            diffview.dir_diff({ a, b })
                                        else
                                            diffview.diff_files({ a, b })
                                        end
                                        Snacks.notify.info("Diffing " .. a .. " against " .. b)
                                        return
                                    end

                                    Snacks.notify.info("Select two entries for the diff")
                                end,
                            },
                            confirm_keep_open = {
                                action = function(picker, item)
                                    item = item or picker:current()
                                    if item then
                                        local path = Snacks.picker.util.path(item)
                                        if path then
                                            vim.cmd("edit " .. vim.fn.fnameescape(path))
                                        end
                                    end
                                end,
                            },
                        },
                        win = {
                            list = {
                                keys = {
                                    -- ["o"] = { { "confirm", "close" } },
                                    ["o"] = "confirm",
                                    ["<CR>"] = "confirm",
                                    -- ["<C-l>"] = "confirm_keep_open",
                                    ["<C-s>"] = "explorer_open", -- open with system application
                                    ["<2-LeftMouse>"] = false,
                                    ["<C-o>"] = { { "pick_win", "jump" }, mode = { "n", "i" } },
                                    ["s"] = "edit_split",
                                    ["S"] = "edit_vsplit",
                                    [","] = "diff",
                                    ["."] = "diff_in_diffview",
                                    ["<c-y>"] = { "yank_relative_path", mode = { "n", "i" } },
                                    ["<c-z>"] = { "yank_absolute_path", mode = { "n", "i" } },
                                    ["<C-e>"] = { "focus_preview", mode = { "n", "i" } },
                                    ["<C-w>"] = { "toggle_focus", mode = { "n", "i" } },
                                    ["<C-t>"] = "picker_grep",
                                    ["<localleader>y"] = "yank_relative_path",
                                    ["<localleader>Y"] = "yank_absolute_path",
                                    ["R"] = "explorer_git_rename",
                                    ["<localleader>fS"] = { "explorer_grep_filter", mode = { "n" } },
                                    ["<localleader>fE"] = { "explorer_files_filter", mode = { "n" } },
                                },
                            },
                        },
                    },
                    files = {
                        hidden = true,
                        ignored = true,
                        exclude = { ".git", "node_modules", ".next" },
                    },
                    grep = {
                        hidden = true,
                        ignored = true,
                        exclude = { ".git", "node_modules", ".next" },
                    },
                    grep_word = {
                        hidden = true,
                        ignored = true,
                        exclude = { ".git", "node_modules", ".next" },
                    },
                    smart = {
                        hidden = true,
                        ignored = true,
                    },
                    gh_issue = {},
                    gh_pr = {},
                    commands = {
                        focus = "list", -- Ensure focus starts on the results list
                    },
                    buffers = {
                        focus = "list", -- Ensure focus starts on the results list
                    },
                    search_history = {
                        focus = "list", -- Ensure focus starts on the results list
                    },
                    select = {
                        focus = "list", -- Ensure focus starts on the results list
                        -- on_show = function(picker)
                        --     vim.schedule(function()
                        --         vim.cmd.stopinsert() -- Drop out of insert mode immediately
                        --     end)
                        -- end,
                    },
                    lsp_references = {
                        layout = "large_preview",
                        -- on_show = function(picker)
                        --     vim.schedule(function()
                        --         vim.cmd.stopinsert() -- Drop out of insert mode immediately
                        --     end)
                        -- end,
                        focus = "list", -- Ensure focus starts on the results list
                        auto_confirm = true, -- Automatically jump if there is only one item
                        live = false, -- global `live = true` above blocks auto_confirm; opt this source out
                        transform = function(item, ctx)
                            -- dont have import statements show up as references in typescript
                            -- (handles both single-line and multi-line `import { ... } from '...';`)
                            if vim.g.snacks_filter_import_refs == false then
                                return item
                            end
                            if not (item.file and item.pos) then
                                return item
                            end

                            local lnum, col = item.pos[1], item.pos[2]
                            local line = item.line
                            if not line then
                                return item
                            end

                            -- word under the reference position, used to confirm it's actually
                            -- one of the named imports (not just any line that looks import-ish)
                            local pre = line:sub(1, col):match("[%w_$]+$") or ""
                            local post = line:sub(col + 1):match("^[%w_$]+") or ""
                            local word = pre .. post
                            if word == "" then
                                return item
                            end

                            local lines
                            if item.buf and vim.api.nvim_buf_is_loaded(item.buf) then
                                lines = vim.api.nvim_buf_get_lines(item.buf, 0, -1, false)
                            else
                                lines = vim.fn.readfile(item.file)
                            end

                            local window = 25
                            local start_idx
                            for i = lnum, math.max(1, lnum - window), -1 do
                                if lines[i] and lines[i]:match("^%s*import%s") then
                                    start_idx = i
                                    break
                                end
                            end
                            if not start_idx then
                                return item
                            end

                            local end_idx
                            for i = lnum, math.min(#lines, lnum + window) do
                                if lines[i] and lines[i]:match("from%s+['\"][^'\"]+['\"]%s*;?%s*$") then
                                    end_idx = i
                                    break
                                end
                            end
                            if not end_idx then
                                return item
                            end

                            local block = table.concat(lines, " ", start_idx, end_idx)
                            -- explicit shape required: import [type] { name, name, ... } from '...';
                            local names = block:match("^%s*import%s+type%s*{(.-)}%s*from%s+['\"][^'\"]+['\"]%s*;?%s*$") or block:match("^%s*import%s*{(.-)}%s*from%s+['\"][^'\"]+['\"]%s*;?%s*$")
                            if not names then
                                return item
                            end

                            for name in names:gmatch("[%w_$]+") do
                                if name == word then
                                    return false
                                end
                            end

                            return item
                        end,
                    },
                    lsp_definitions = {
                        layout = "large_preview",
                        focus = "list", -- Ensure focus starts on the results list
                        auto_confirm = true, -- Automatically jump if there is only one item
                        live = false, -- global `live = true` above blocks auto_confirm; opt this source out
                    },
                    lsp_code_actions = {
                        transform = function(item, ctx)
                            --  1. Disable @typescript-eslint/no-unsafe-assignment for this line [eslint]
                            --  2. Disable @typescript-eslint/no-unsafe-assignment for the entire file [eslint]
                            --  3. Show documentation for @typescript-eslint/no-unsafe-assignment [eslint]
                            --  4. Disable @typescript-eslint/no-unsafe-call for this line [eslint]
                            --  5. Disable @typescript-eslint/no-unsafe-call for the entire file [eslint]
                            --  6. Show documentation for @typescript-eslint/no-unsafe-call [eslint]
                            --  7. Update import from "./canonicalPath" [vtsls]
                            --  8. Add missing function declaration 'unparseMemberRef' [vtsls]
                            --  9. Convert default export to named export [vtsls]
                            -- 10. Convert named export to default export [vtsls]
                            -- 11. Convert namespace import to named imports [vtsls]
                            -- 12. Convert named imports to default import [vtsls]
                            -- 13. Convert named imports to namespace import [vtsls]
                            -- 14. Extract to typedef [vtsls]
                            -- 15. Extract to type alias [vtsls]
                            -- 16. Extract to interface [vtsls]
                            --
                            -- item.text holds the title/description of the code action
                            if item.text and item.text:lower():match("update.*import") then
                                item.score = 10000 -- Forces the item to stick to the top
                            end
                            return item
                        end,
                    },
                },
                actions = {
                    yank_relative_path = function(picker, item)
                        item = item or picker:current()
                        local path = item and Snacks.picker.util.path(item)
                        if not path then
                            return
                        end
                        local rel = vim.fn.fnamemodify(path, ":.")
                        vim.fn.setreg("+", rel)
                        Snacks.notify.info("Copied: " .. rel)
                    end,
                    yank_absolute_path = function(picker, item)
                        item = item or picker:current()
                        local path = item and Snacks.picker.util.path(item)
                        if not path then
                            return
                        end
                        vim.fn.setreg("+", path)
                        Snacks.notify.info("Copied: " .. path)
                    end,
                    explorer_git_rename = function(picker, item)
                        require("custom-utils.explorer_git_rename").rename(picker, item)
                    end,
                    explorer_grep_filter = function(picker)
                        local snacks_search = require("custom-utils.snacks_search")
                        snacks_search.grep_with_filter_prompt({ prefill = snacks_search.explorer_selection_prefill(picker) })
                    end,
                    explorer_files_filter = function(picker)
                        local snacks_search = require("custom-utils.snacks_search")
                        snacks_search.files_with_filter_prompt({ prefill = snacks_search.explorer_selection_prefill(picker) })
                    end,
                    qflist = function(picker)
                        -- Get currently selected items (or all filtered items if none are marked)
                        local sel = picker:selected()
                        local items = #sel > 0 and sel or picker:items()

                        -- Convert snacks picker items into standard Neovim quickfix items
                        local qf_items = {}
                        for _, item in ipairs(items) do
                            local filename = Snacks.picker.util.path(item)
                            if filename then
                                table.insert(qf_items, {
                                    filename = filename,
                                    lnum = item.pos and item.pos[1] or 1,
                                    col = item.pos and item.pos[2] + 1 or 1,
                                    text = item.line or item.comment or item.text or "",
                                })
                            end
                        end

                        -- Close the picker before notifying so the message isn't hidden
                        picker:close()

                        -- Populate the quickfix list without opening the window
                        if #qf_items > 0 then
                            vim.fn.setqflist(qf_items, "r")
                            Snacks.notify.info(string.format("Added %d items to the quickfix list", #qf_items))
                        else
                            Snacks.notify.warn("No valid items to add to the quickfix list")
                        end
                    end,
                },
                win = {
                    -- Apply overrides globally across all inner picker windows
                    input = {
                        keys = {
                            ["o"] = { "confirm", mode = { "n" } },
                            ["<C-s>"] = "explorer_open", -- open with system application
                            ["<2-LeftMouse>"] = false,
                            ["<Esc>"] = { "close", mode = { "n", "i" } },
                            ["<C-o>"] = { { "pick_win", "jump" }, mode = { "n", "i" } },
                            ["s"] = "edit_split",
                            ["S"] = "edit_vsplit",
                            ["P"] = { "toggle_preview", mode = { "n" } },
                            ["<c-y>"] = { "yank_relative_path", mode = { "n", "i" } },
                            ["<c-z>"] = { "yank_absolute_path", mode = { "n", "i" } },
                            ["<localleader>y"] = "yank_relative_path",
                            ["<localleader>Y"] = "yank_absolute_path",
                            ["<C-t>"] = { "picker_grep", mode = { "n", "i" } },
                            ["<C-e>"] = { "focus_preview", mode = { "n", "i" } },
                            ["<C-w>"] = { "toggle_focus", mode = { "n", "i" } },
                            ["<C-x>"] = {
                                function(picker)
                                    vim.cmd("stopinsert")
                                end,
                                mode = { "i" },
                                desc = "Escape to normal mode",
                            },
                        },
                    },
                    list = {
                        keys = {
                            ["o"] = "confirm",
                            ["<2-LeftMouse>"] = false,
                            ["P"] = { "toggle_preview", mode = { "n", "i" } },
                            ["<C-w>"] = { "toggle_focus", mode = { "n", "i" } },
                            ["<C-e>"] = { "focus_preview", mode = { "n", "i" } },
                        },
                    },
                    preview = {
                        keys = {
                            ["<2-LeftMouse>"] = false,
                            ["P"] = { "toggle_preview", mode = { "n", "i" } },
                            ["i"] = "focus_input",
                            ["a"] = "focus_list",
                        },
                    },
                },
            },
            -- statuscolumn = { enabled = false },
            ---@class snacks.terminal.Config
            terminal = {
                enabled = false,
                win = {
                    wo = {
                        winhighlight = "Normal:NormalDark,NormalNC:NormalDark",
                    },
                },
            },
            ---@class snacks.input.Config
            input = { enabled = false },
            ---@class snacks.explorer.Config
            explorer = { enabled = true, replace_netrw = true },
            ---@class snacks.bigfile.Config
            bigfile = {
                enabled = true,
                notify = false,
                -- size = 6 * 1024 * 1024, -- 6 MB
                -- line_length = 1500,
                -- setup = function(ctx)
                --     -- if vim.fn.exists(":NoMatchParen") ~= 0 then
                --     --     vim.cmd([[NoMatchParen]])
                --     -- end
                --     -- Snacks.util.wo(0, { foldmethod = "manual", statuscolumn = "", conceallevel = 0 })
                --     vim.b.completion = false
                --     vim.b.minianimate_disable = true
                --     vim.b.minihipatterns_disable = true
                --     vim.schedule(function()
                --         if vim.api.nvim_buf_is_valid(ctx.buf) then
                --             vim.bo[ctx.buf].syntax = ctx.ft -- simplistic highlighitng and folding, keeps as bigifle
                --             -- vim.bo[ctx.buf].filetype = ctx.ft -- full highlithing and folding, turns into actual filetype
                --         end
                --     end)
                --     if vim.o.laststatus ~= 2 then
                --         vim.o.laststatus = 2
                --     end
                -- end,
            },
        },

        keys = {
            {
                "<localleader>fZ",
                function()
                    -- Snacks.explorer.reveal({ cwd = LazyVim.root() })
                    Snacks.explorer({ cwd = LazyVim.root(), layout = "explorer_sidebar" })
                end,
                desc = "Explorer Snacks (root dir)",
            },
            {
                "<localleader>fz",
                function()
                    Snacks.explorer({ layout = "explorer_float_center" })
                    -- Snacks.explorer()
                end,
                desc = "Explorer Snacks (cwd)",
            },
            {
                "<localleader>e",
                function()
                    Snacks.explorer({ layout = "large_preview" })
                end,
                desc = "Explorer Snacks Float (cwd)",
            },
            {
                "<localleader>E",
                function()
                    -- Get the full path of the parent directory of the current active file
                    local current_file_dir = vim.fn.expand("%:p:h")

                    -- If it's a valid directory, use it as the explorer root and follow the file
                    if vim.fn.isdirectory(current_file_dir) == 1 then
                        Snacks.explorer({
                            cwd = current_file_dir,
                            layout = "large_preview",
                            -- layout = "explorer_sidebar",
                            -- follow_file = true,
                        })
                    else
                        -- Fallback default if you are on an empty/unnamed buffer
                        Snacks.explorer({ follow_file = true, layout = "large_preview" })
                    end
                end,
                desc = "Explorer Snacks Float (root dir)",
            },
            {
                "<localleader>fa",
                function()
                    local explorer = Snacks.picker.get({ source = "explorer" })[1]
                    if explorer then
                        explorer:close()
                    else
                        Snacks.explorer({
                            -- cwd = current_file_dir,
                            -- layout = "explorer_float_center",
                            layout = "explorer_sidebar",
                            -- follow_file = true,
                        })
                        -- Snacks.explorer({ layout = "explorer_float_left" })
                    end

                    -- Snacks.explorer({ layout = "explorer_sidebar" })
                    -- Snacks.explorer()
                end,
                desc = "Explorer Snacks Reveal",
            },
            {
                "<localleader>fA",
                function()
                    local explorer = Snacks.picker.get({ source = "explorer" })[1]
                    if explorer then
                        explorer:close()
                    else
                        -- Get the full path of the parent directory of the current active file
                        local current_file_dir = vim.fn.expand("%:p:h")

                        -- If it's a valid directory, use it as the explorer root and follow the file
                        if vim.fn.isdirectory(current_file_dir) == 1 then
                            Snacks.explorer({
                                cwd = current_file_dir,
                                -- layout = "explorer_float_center",
                                -- layout = "explorer_sidebar",
                                -- follow_file = true,
                            })
                        else
                            -- Fallback default if you are on an empty/unnamed buffer
                            Snacks.explorer({ follow_file = true })
                        end
                        -- Snacks.explorer({ layout = "explorer_float_center", follow_file = true })
                    end
                end,
                desc = "Explorer Snacks Float (current file)",
            },
            -- +------------------------------------+---------------------------------------+-----------------------------------------------+
            -- | FzfLua Command                     | Snacks Picker Equivalent              | Description                                   |
            -- +------------------------------------+---------------------------------------+-----------------------------------------------+
            -- | FzfLua.lsp_references()            | Snacks.picker.lsp_references()        | Find all references under cursor              |
            -- | FzfLua.lsp_definitions()           | Snacks.picker.lsp_definitions()       | Jump to definition                            |
            -- | FzfLua.lsp_typedefs()              | Snacks.picker.lsp_typedefs()          | Jump to type definition                       |
            -- | FzfLua.lsp_implementations()       | Snacks.picker.lsp_implementations()   | Jump to implementation                        |
            -- | FzfLua.lsp_document_symbols()      | Snacks.picker.lsp_symbols()           | Filter treesitter/LSP symbols in buffer       |
            -- | FzfLua.diagnostics_document()      | Snacks.picker.diagnostics()           | Buffer diagnostics (errors/warnings)          |
            -- | FzfLua.diagnostics_workspace()     | Snacks.picker.diagnostics()           | Workspace-wide diagnostics                    |
            -- | (None)                             | Snacks.picker.explorer()              | Built-in sidebar file tree explorer           |
            -- | (None)                             | Snacks.picker.clipboards()            | Search system clipboard history histories     |
            -- |-(None)                             | Snacks.picker.lazy()                  | Search installed lazy.nvim plugins / specs    |
            -- +------------------------------------+---------------------------------------+-----------------------------------------------+
            -- stylua: ignore start
            { "<localleader>fB", function() Snacks.picker.git_grep() end, desc = "fuzzy get_grep", },
            { "<localleader>fD", function() Snacks.picker.git_diff() end, desc = "fuzzy git diff", },
            { "<localleader>fE", function() require("custom-utils.snacks_search").files_with_filter_prompt() end, desc = "fuzzy files with include/exclude filters", },
            { "<localleader>fL", function() Snacks.picker.lines() end, desc = "fuzzy lines grep search", },
            { "<localleader>fO", function() Snacks.picker.lsp_symbols() end, desc = "fuzzy symbols", },
            { "<localleader>fP", function() Snacks.picker.projects({ focus = "list" }) end, desc = "fuzzy projects", },
            { "<localleader>fQ", function() Snacks.picker.loclist({ focus = "list" }) end, desc = "fuzzy loclist", },
            { "<localleader>fR", function() Snacks.picker.git_files() end, desc = "fuzzy git files", },
            { "<localleader>fS", function() require("custom-utils.snacks_search").grep_with_filter_prompt() end, desc = "fuzzy text search with include/exclude filters", },
            { "<localleader>fb", function() Snacks.picker.buffers() end, desc = "fuzzy buffers", },
            { "<localleader>fd", function() Snacks.picker.git_status() end, desc = "fuzzy git status", },
            { "<localleader>fe", function() Snacks.picker.files() end, desc = "fuzzy files", },
            { "<localleader>ff", function() Snacks.picker.resume() end, desc = "fuzzy resume", },
            { "<localleader>fg", function() Snacks.picker.grep() end, desc = "fuzzy grep search", },
            { "<localleader>fj", function() Snacks.picker.jumps({ focus = "list" }) end, desc = "fuzzy jumps", },
            { "<localleader>fl", function() Snacks.picker.lines({ args = { "--fixed-strings" }, }) end, desc = "fuzzy lines text search", },
            { "<localleader>fo", function() Snacks.picker.lsp_workspace_symbols() end, desc = "fuzzy workspace symbols", },
            { "<localleader>fq", function() Snacks.picker.qflist({ focus = "list" }) end, desc = "fuzzy quickfix", },
            { "<localleader>fr", function() Snacks.picker.recent() end, desc = "fuzzy recent files", },
            { "<localleader>fs", function() Snacks.picker.grep({ args = { "--fixed-strings" }, filter = { transform = function(picker, filter) filter.search = picker.input.filter.search end }, }) end, desc = "fuzzy text search", },
            { "<localleader>fw", function() Snacks.picker.grep_word() end, desc = "fuzzy word search", },
            { "<localleader>f'", function() Snacks.picker.marks({ focus = "list" }) end, desc = "fuzzy marks", },
            {
                "<localleader>'",
                function()
                    Snacks.picker.marks({
                        focus = "list",
                        transform = function(item)
                            return item.label:match("^[a-zA-Z]$") ~= nil
                        end,
                    })
                end,
                desc = "fuzzy named marks",
            },
            { "<localleader>f<space>", function() Snacks.picker.smart() end, desc = "fuzzy smart", },

            { "<localleader>ai", function() Snacks.picker.icons() end, desc = "fuzzy icons", },

            { "<localleader>na", function() Snacks.picker.autocmds() end, desc = "fuzzy autocmds", },
            { "<localleader>nc", function() Snacks.picker.colorschemes({ focus = "list" }) end, desc = "fuzzy colorschemes", },
            { "<localleader>nC", function() Snacks.picker.highlights() end, desc = "fuzzy color highlights", },
            { "<localleader>nh", function() Snacks.picker.help() end, desc = "fuzzy help", },
            { "<localleader>nn", function() Snacks.picker.notifications({ focus = "list" }) end, desc = "fuzzy notifications", },
            { "<localleader>nM", '<cmd>messages<cr>', desc = "show messages", },
            { "<localleader>nm", function() 
                local result = vim.api.nvim_exec2("messages", { output = true })
                local messages = vim.split(result.output, "\n")
                local win = Snacks.win({
                    title = " Messages ",
                    title_pos = "center",
                    text = messages,
                    ft = "log",
                    width = 0.8,
                    height = 0.8,
                    border = "rounded",
                    enter = true,
                    wo = {number = false, relativenumber = false, wrap = false},
                    bo = {modifiable = false, readonly = true},
                    keys = {q = "close"},
                })
                vim.api.nvim_win_set_cursor(win.win, { #messages, 0})
            end, desc = "show messages float", },
            { "<localleader>nL", function() Snacks.picker.lsp_config({ focus = "list" }) end, desc = "fuzzy lsp_info", },
            { "<localleader>no", function() Snacks.picker.treesitter() end, desc = "fuzzy treesitter", },
            { "<localleader>np", function() Snacks.picker.commands({ focus = "input" }) end, desc = "fuzzy commands picker", },
            { "<localleader>nP", function() Snacks.picker.pickers({ focus = "list" }) end, desc = "fuzzy snacks pickers", },
            { "<localleader>nu", function() Snacks.picker.undo({ focus = "list" }) end, desc = "fuzzy undo", },
            { "<localleader>n/", function() Snacks.picker.search_history() end, desc = "fuzzy search history", },
            { "<localleader>n?", function() Snacks.picker.keymaps() end, desc = "fuzzy keymaps", },
            { "<localleader>n:", function() Snacks.picker.command_history() end, desc = "fuzzy command history", },
            { '<localleader>n"', function() Snacks.picker.registers() end, desc = "fuzzy registers", },
            { 'z=', function() Snacks.picker.spelling({ focus = "list" }) end, desc = "fuzzy spelling", },
            { 's=', function() Snacks.picker.spelling({ focus = "list" }) end, desc = "fuzzy spelling", },

            { "<localleader>gb", function() Snacks.picker.git_log_line({ focus = "list"}) end, desc = "fuzzy git blame line", },
            { "<localleader>gc", function() Snacks.picker.git_log({ focus = "list"}) end, desc = "fuzzy git log", },
            { "<localleader>gC", function() Snacks.picker.git_log_file({ focus = "list"}) end, desc = "fuzzy git log file", },
            { "<localleader>gd", function() Snacks.picker.git_status({ focus = "list"}) end, desc = "fuzzy git status", },
            { "<localleader>gD", function() Snacks.picker.git_diff({ focus = "list"}) end, desc = "fuzzy git diff", },
            { "<localleader>gn", function() Snacks.picker.git_branches({ focus = "list"}) end, desc = "fuzzy git branch", },
            { "<localleader>gr", function() Snacks.picker.git_stash({ focus = "list"}) end, desc = "fuzzy git stash", },
            { "<localleader>gi", function() Snacks.picker.gh_issue() end, desc = "fuzzy git issue (open)", },
            { "<localleader>gI", function() Snacks.picker.gh_issue({state="all"}) end, desc = "fuzzy git issue (all)", },
            { "<localleader>gp", function() Snacks.picker.gh_pr() end, desc = "fuzzy github pr (open)", },
            { "<localleader>gP", function() Snacks.picker.gh_pr({state="all"}) end, desc = "fuzzy github pr (all)", },

            -- stylua: ignore end
        },
        config = function(_, opts)
            require("snacks").setup(opts)
            require("custom-utils.clue_toggle").toggle_map({ "<localleader>uR" }, {
                name = "Filter Import Statements from LSP References",
                get = function()
                    return vim.g.snacks_filter_import_refs ~= false
                end,
                set = function(state)
                    vim.g.snacks_filter_import_refs = state
                end,
            })
        end,
    },
    {
        "christoomey/vim-tmux-navigator",
        event = "VimEnter",
        cmd = {
            "TmuxNavigateLeft",
            "TmuxNavigateDown",
            "TmuxNavigateUp",
            "TmuxNavigateRight",
            "TmuxNavigatePrevious",
            "TmuxNavigatorProcessList",
        },
        keys = {
            { "<c-h>", "<cmd><C-U>TmuxNavigateLeft<cr>" },
            { "<c-j>", "<cmd><C-U>TmuxNavigateDown<cr>" },
            { "<c-k>", "<cmd><C-U>TmuxNavigateUp<cr>" },
            { "<c-l>", "<cmd><C-U>TmuxNavigateRight<cr>" },
            { "<c-\\>", "<cmd><C-U>TmuxNavigatePrevious<cr>" },
        },
    },
    {
        "dstein64/nvim-scrollview",
        enabled = true,
        config = function()
            require("scrollview").setup({
                on_startup = false,
                excluded_filetypes = { "nerdtree" },
                hide_on_text_intersect = true,
                -- signs_scrollbar_overlap = "under",
                -- current_only = true,
                -- base = "buffer",
                -- column = 80,
                -- signs_on_startup = { "all" },
                signs_on_startup = { "latestchange", "conflicts", "diagnostics", "cursor", "folds", "keywords", "search", "spell" },
                -- signs_on_startup = { "diagnostics", "folds", "keywords", "search", "spell" },
                -- diagnostics_severities = { vim.diagnostic.severity.ERROR },
            })
            -- Uncoment below to show gitsigns in the minimap
            -- require("scrollview.contrib.gitsigns").setup({ enabled = true, only_first_line = true })
            require("custom-utils.clue_toggle").toggle_map({ "<localleader>uM" }, {
                name = "Scrollview",
                get = function()
                    return vim.g.scrollview_enabled
                end,
                set = function(state)
                    if state then
                        vim.cmd("ScrollViewEnable")
                    else
                        vim.cmd("ScrollViewDisable")
                    end
                end,
            })
        end,
    },
    {
        "nvim-mini/mini.nvim",
        event = "VeryLazy",
        version = false,
        enabled = true,
        config = function(_, opts)
            local mini_map = require("mini.map")
            mini_map.setup({
                -- Highlight integrations (none by default)
                integrations = {
                    mini_map.gen_integration.builtin_search(),
                    mini_map.gen_integration.diff(),
                    mini_map.gen_integration.diagnostic({
                        error = "DiagnosticFloatingError",
                        warn = "DiagnosticFloatingWarn",
                        info = "DiagnosticFloatingInfo",
                        hint = "DiagnosticFloatingHint",
                    }),
                    mini_map.gen_integration.gitsigns(),
                },

                -- Symbols used to display data
                symbols = {
                    -- Encode symbols. See `:h MiniMap.config` for specification and
                    -- `:h MiniMap.gen_encode_symbols` for pre-built ones.
                    -- Default: solid blocks with 3x2 resolution.
                    encode = require("mini.map").gen_encode_symbols.block("2x1"), -- '1x2'`, `'2x1'`, `'2x2'`, `'3x2'`
                    -- encode = mini_map.gen_encode_symbols.dot("4x2"), -- 4x2  3x2
                    -- encode = require("mini.map").gen_encode_symbols.shade("1x2"), -- 1x2   2x1
                    -- encode = { "1", "2", "3", "4", resolution = { row encode= 1, col = 2 } },

                    -- Scrollbar parts for view and line. Use empty string to disable any.

                    -- Some suggestions for scrollbar symbols:
                    -- - View-line pairs: '▒' and '█'.
                    -- - Line - '🮚', '▶'.
                    -- - View - '╎', '┋', '┋'.

                    scroll_line = "█", -- █
                    scroll_view = "|", -- ┃
                },

                -- Window options
                window = {
                    -- Whether window is focusable in normal way (with `wincmd` or mouse)
                    focusable = false,

                    -- Side to stick ('left' or 'right')
                    side = "right",

                    -- Whether to show count of multiple integration highlights
                    show_integration_count = true,

                    -- Total width
                    width = 10,

                    -- Value of 'winblend' option
                    winblend = 25,

                    -- Z-index
                    zindex = 10,
                },
            })
            require("custom-utils.clue_toggle").toggle_map({ "<localleader>um" }, {
                name = "Mini Map",
                get = function()
                    local win_id = require("mini.map").current.win_data[vim.api.nvim_get_current_tabpage()]
                    return win_id ~= nil and vim.api.nvim_win_is_valid(win_id)
                end,
                set = function()
                    require("mini.map").toggle()
                end,
            })
        end,
    },
    {
        "nvim-mini/mini.diff",
        event = "VeryLazy",
        enabled = true,
        config = function(_, opts)
            require("mini.diff").setup(opts)
            require("custom-utils.clue_toggle").toggle_map({ "<localleader>ud" }, {
                name = "Mini Diff Overlay",
                get = function()
                    local data = require("mini.diff").get_buf_data(0)
                    return data ~= nil and data.overlay == true
                end,
                set = function()
                    require("mini.diff").toggle_overlay(0)
                end,
            })

            local overlay_all = false

            local function sync_overlay(buf)
                local diff = require("mini.diff")
                local data = diff.get_buf_data(buf)
                if data ~= nil and data.overlay ~= overlay_all then
                    diff.toggle_overlay(buf)
                end
            end

            vim.api.nvim_create_autocmd("User", {
                pattern = "MiniDiffUpdated",
                callback = function(args)
                    if overlay_all then
                        sync_overlay(args.buf)
                    end
                end,
            })

            require("custom-utils.clue_toggle").toggle_map({ "<localleader>uD" }, {
                name = "Mini Diff Overlay (all buffers)",
                get = function()
                    return overlay_all
                end,
                set = function(state)
                    overlay_all = state
                    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                        sync_overlay(buf)
                    end
                end,
            })
        end,
        opts = {
            view = {
                style = "sign",
                signs = {
                    add = "▎",
                    change = "▎",
                    delete = "",
                },
            },
            options = {
                -- algorithm = "myers",
                -- algorithm = "minimal",
                algorithm = "histogram",
                -- algorithm = "patience",
                indent_whitespace = true,
                indent_whitespace_change = true,
                indent_heuristic = true,
                linematch = 0,
            },
            mappings = {
                apply = "",
                reset = "",
                textobject = "",
                goto_first = "",
                goto_prev = "",
                goto_next = "",
                goto_last = "",
            },
        },
    },
    {
        "kiyoon/repeatable-move.nvim",
        dependencies = { "nvim-treesitter/nvim-treesitter-textobjects" },
    },
    {
        "lewis6991/gitsigns.nvim",
        event = "LazyFile",
        enabled = true,
        -- TODO: get rid of this in favor of https://github.com/yt20chill/inline_git_blame.nvim
        -- find different pluginf or side by side diffs, dont even know if want that, diffview?
        dependencies = {
            {
                -- dep because my config uses repeatable-move
                "kiyoon/repeatable-move.nvim",
                dependencies = { "nvim-treesitter/nvim-treesitter-textobjects" },
            },
        },
        opts = {
            current_line_blame = false,
            word_diff = false,
            current_line_blame_opts = {
                delay = 0,
            },
            signs = {
                add = { text = "▎" },
                change = { text = "▎" },
                delete = { text = "" },
                topdelete = { text = "" },
                changedelete = { text = "▎" },
                untracked = { text = "▎" },
            },
            signs_staged = {
                add = { text = "▎" },
                change = { text = "▎" },
                delete = { text = "" },
                topdelete = { text = "" },
                changedelete = { text = "▎" },
            },
        },
        config = function(_, opts)
            local on_attach_only = true

            local function setup_maps(buffer)
                local gs = require("gitsigns")

                local function map(mode, l, r, desc)
                    vim.keymap.set(mode, l, r, { buffer = buffer, desc = desc, silent = true })
                end

                local next_hunk = function()
                    if vim.wo.diff then
                        vim.cmd.normal({ "]c", bang = true })
                    else
                        gs.nav_hunk("next")
                    end
                end

                local prev_hunk = function()
                    if vim.wo.diff then
                        vim.cmd.normal({ "[c", bang = true })
                    else
                        gs.nav_hunk("prev")
                    end
                end

                local repeat_move = require("repeatable_move")
                local repeatable_next_hunk, repeatable_prev_hunk = repeat_move.make_repeatable_move_pair(next_hunk, prev_hunk)

                -- stylua: ignore start
                map("n", "]h", repeatable_next_hunk, "Next Hunk")
                map("n", "[h", repeatable_prev_hunk, "Prev Hunk")
                map("n", "]H", function() gs.nav_hunk("last") end, "Last Hunk")
                map("n", "[H", function() gs.nav_hunk("first") end, "First Hunk")

                map("n", "ghs", gs.stage_hunk, "Stage Hunk")
                map("x", "ghs", function() gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "Stage Hunk (Visual)")
                map("n", "ghS", gs.undo_stage_hunk, "Undo Stage Hunk")
                map("n", "ghr", gs.reset_hunk, "Reset Hunk")
                map("x", "ghr", function() gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "Reset Hunk (Visual)")

                map("n", "ghfr", gs.reset_buffer, "Reset Buffer")
                map("n", "ghfs", gs.stage_buffer, "Stage Buffer")

                map("n", "ghd", gs.preview_hunk_inline, "Hunk Diff Preview Inline")
                map("n", "ghh", gs.preview_hunk, "Hunk Diff Hover")
                map("n", "<localleader>hB", function() Snacks.git.blame_line() end, "Snacks Blame Line")
                map("n", "ghb", function() gs.blame_line({ full = true }) end, "Blame Line")
                -- stylua: ignore end
                require("custom-utils.clue_toggle").toggle_map({ "<localleader>uB" }, {
                    name = "Blame Buffer",
                    get = function()
                        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                            local name = vim.api.nvim_buf_get_name(buf)
                            if name:match("^gitsigns%-blame:") then
                                return true
                            end
                        end
                        return false
                    end,
                    set = function(state)
                        if state then
                            gs.blame()
                        else
                            for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                                if vim.api.nvim_buf_get_name(buf):match("^gitsigns%-blame:") then
                                    vim.api.nvim_buf_delete(buf, { force = true })
                                end
                            end
                        end
                    end,
                })
                require("custom-utils.clue_toggle").toggle_map({ "<localleader>ub" }, {
                    name = "Inline Blame",
                    get = function()
                        return require("gitsigns.config").config.current_line_blame
                    end,
                    set = function()
                        gs.toggle_current_line_blame()
                    end,
                })
                require("custom-utils.clue_toggle").toggle_map({ "<localleader>uh" }, {
                    name = "Word Diff",
                    get = function()
                        return require("gitsigns.config").config.word_diff
                    end,
                    set = function()
                        gs.toggle_word_diff()
                    end,
                })
                require("custom-utils.clue_toggle").toggle_map({ "<localleader>uH" }, {
                    name = "Deleted Lines",
                    get = function()
                        return require("gitsigns.config").config.show_deleted
                    end,
                    set = function()
                        gs.toggle_deleted()
                    end,
                })

                local function gitsigns_diff_win()
                    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
                        local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
                        if name:match("^gitsigns://") then
                            return win
                        end
                    end
                end

                local function close_gitsigns_diff()
                    vim.cmd("diffoff!")
                    local win = gitsigns_diff_win()
                    if win then
                        vim.api.nvim_win_close(win, true)
                    end
                end

                -- "base" (gt) or "last_commit" (gT), tagged on the diff window when opened
                local function open_gitsigns_diff(kind)
                    gs.diffthis(kind == "last_commit" and "~" or nil, nil, function()
                        vim.schedule(function()
                            local win = gitsigns_diff_win()
                            if win then
                                vim.w[win].gitsigns_diff_kind = kind
                            end
                        end)
                    end)
                end

                local function toggle_gitsigns_diff(kind)
                    local win = gitsigns_diff_win()
                    if not win then
                        open_gitsigns_diff(kind)
                        return
                    end
                    local open_kind = vim.w[win].gitsigns_diff_kind
                    close_gitsigns_diff()
                    if open_kind ~= kind then
                        vim.schedule(function()
                            open_gitsigns_diff(kind)
                        end)
                    end
                end

                map("n", "<localleader>gt", function()
                    toggle_gitsigns_diff("base")
                end, "Diff This (against current hunk base)")

                map("n", "<localleader>gT", function()
                    toggle_gitsigns_diff("last_commit")
                end, "Diff This (against last commit)")

                map({ "x", "o" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", "GitSigns Select Hunk")

                require("custom-utils.clue_triggers").ensure(buffer)
            end

            if on_attach_only then
                opts.on_attach = setup_maps
            else
                setup_maps()
            end

            require("gitsigns").setup(opts)
        end,
    },
    {
        "andymass/vim-matchup",
        enabled = true,
        event = "BufReadPost",
        init = function()
            vim.g.matchup_matchparen_offscreen = { method = "popup" }
        end,
    },
    {
        "windwp/nvim-ts-autotag",
        event = "LazyFile",
        opts = {
            -- opts = {
            --     -- Defaults
            --     enable_close = true, -- Auto close tags
            --     enable_rename = true, -- Auto rename pairs of tags
            --     enable_close_on_slash = false, -- Auto close on trailing </
            -- },
            -- -- Also override individual filetype configs, these take priority.
            -- -- Empty by default, useful if one of the "opts" global settings
            -- -- doesn't work well in a specific filetype
            -- per_filetype = {
            --     ["markdown"] = {
            --         enable_close = true,
            --         enable_rename = true, -- Auto rename pairs of tags
            --         enable_close_on_slash = true, -- Auto close on trailing </
            --     },
            -- },
        },
    },
    -- {
    --     "hrsh7th/nvim-cmp",
    --     opts = {
    --         experimental = {
    --             ghost_text = false,
    --         },
    --     },
    -- },
    {
        "saghen/blink.cmp",
        version = not vim.g.lazyvim_blink_main and "*",
        build = vim.g.lazyvim_blink_main and "cargo build --release",
        opts_extend = {
            "sources.completion.enabled_providers",
            "sources.compat",
            "sources.default",
        },
        dependencies = {
            "rafamadriz/friendly-snippets",
            -- add blink.compat to dependencies
            {
                "saghen/blink.compat",
                optional = true, -- make optional so it's only enabled if any extras need it
                opts = {},
                version = not vim.g.lazyvim_blink_main and "*",
            },
        },
        event = { "InsertEnter", "CmdlineEnter" },

        ---@module 'blink.cmp'
        ---@type blink.cmp.Config
        opts = {
            snippets = {
                preset = "default",
            },

            appearance = {
                -- sets the fallback highlight groups to nvim-cmp's highlight groups
                -- useful for when your theme doesn't support blink.cmp
                -- will be removed in a future release, assuming themes add support
                use_nvim_cmp_as_default = false,
                -- set to 'mono' for 'Nerd Font Mono' or 'normal' for 'Nerd Font'
                -- adjusts spacing to ensure icons are aligned
                nerd_font_variant = "mono",
            },

            completion = {
                accept = {
                    auto_brackets = {
                        enabled = false,
                    },
                },
                list = {
                    selection = {
                        preselect = false,
                        auto_insert = true,
                    },
                    cycle = { from_top = true, from_bottom = true },
                },
                menu = {
                    auto_show = function()
                        return vim.g.blink_auto_show
                    end,
                    draw = {
                        treesitter = { "lsp" },
                    },
                },
                documentation = {
                    auto_show = true,
                    auto_show_delay_ms = 100,
                },
                ghost_text = {
                    enabled = false,
                    -- enabled = function()
                    --     if vim.tbl_contains({ "text", "plaintex", "typst", "gitcommit", "markdown" }, vim.bo.filetype) then
                    --         return false
                    --     end
                    --     local node = vim.treesitter.get_node()
                    --     if node then
                    --         local t = node:type()
                    --         if t == "string" or t == "string_content" or t == "string_fragment" or t == "template_string" or t == "comment" or t == "comment_content" or t == "line_comment" or t == "block_comment" then
                    --             return false
                    --         end
                    --     end
                    --     return true
                    -- end,
                },
            },

            -- experimental signature help support
            -- signature = { enabled = true },

            sources = {
                -- adding any nvim-cmp sources here will enable them
                -- with blink.compat
                compat = {},
                default = { "lsp", "path", "snippets", "buffer" },
            },

            cmdline = {
                enabled = true,
                keymap = {
                    preset = "cmdline",
                    -- ["<CR>"] = { "select_and_accept", "fallback" },
                    ["<Right>"] = false,
                    ["<Left>"] = false,
                },
                completion = {
                    list = { selection = { preselect = false } },
                    menu = {
                        -- auto_show = false,
                        auto_show = function(ctx)
                            return vim.fn.getcmdtype() == ":"
                        end,
                    },
                    ghost_text = { enabled = true },
                },
            },

            keymap = {
                preset = "enter",
                ["<C-y>"] = { "cancel", "show", "fallback" },
                ["<C-h>"] = { "hide_signature", "show_signature", "fallback" },
                ["<C-k>"] = { "hide_documentation", "show_documentation", "fallback" },
                -- ["<C-j>"] = { "select_and_accept", "fallback" },
                -- ["<CR>"] = { "cancel", "fallback" },
                -- ["<C-y>"] = { "select_and_accept" },
                ["<Tab>"] = { "select_next", "select_and_accept", "fallback" }, -- overridden in config() using vim.g.blink_tab_show
                ["<S-Tab>"] = { "select_prev", "fallback" },
                ["<Up>"] = { "fallback" },
                ["<Down>"] = { "fallback" },
                -- ["<Esc>"] = { "cancel", "fallback" },
                ["<Esc>"] = {
                    function(cmp)
                        if cmp.is_visible() then
                            cmp.hide()
                            vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
                            return true
                        end
                    end,
                    "fallback",
                },
            },
        },
        ---@param opts blink.cmp.Config | { sources: { compat: string[] } }
        config = function(_, opts)
            if opts.snippets and opts.snippets.preset == "default" then
                opts.snippets.expand = LazyVim.cmp.expand
            end
            -- setup compat sources
            local enabled = opts.sources.default
            for _, source in ipairs(opts.sources.compat or {}) do
                opts.sources.providers[source] = vim.tbl_deep_extend("force", { name = source, module = "blink.compat.source" }, opts.sources.providers[source] or {})
                if type(enabled) == "table" and not vim.tbl_contains(enabled, source) then
                    table.insert(enabled, source)
                end
            end

            -- add ai_accept to <Tab> key
            if not opts.keymap["<Tab>"] then
                if opts.keymap.preset == "super-tab" then -- super-tab
                    opts.keymap["<Tab>"] = {
                        require("blink.cmp.keymap.presets").get("super-tab")["<Tab>"][1],
                        LazyVim.cmp.map({ "snippet_forward", "ai_nes", "ai_accept" }),
                        "fallback",
                    }
                else -- other presets
                    opts.keymap["<Tab>"] = {
                        LazyVim.cmp.map({ "snippet_forward", "ai_nes", "ai_accept" }),
                        "fallback",
                    }
                end
            end

            -- Unset custom prop to pass blink.cmp validation
            opts.sources.compat = nil

            -- check if we need to override symbol kinds
            for _, provider in pairs(opts.sources.providers or {}) do
                ---@cast provider blink.cmp.SourceProviderConfig|{kind?:string}
                if provider.kind then
                    local CompletionItemKind = require("blink.cmp.types").CompletionItemKind
                    local kind_idx = #CompletionItemKind + 1

                    CompletionItemKind[kind_idx] = provider.kind
                    ---@diagnostic disable-next-line: no-unknown
                    CompletionItemKind[provider.kind] = kind_idx

                    ---@type fun(ctx: blink.cmp.Context, items: blink.cmp.CompletionItem[]): blink.cmp.CompletionItem[]
                    local transform_items = provider.transform_items
                    ---@param ctx blink.cmp.Context
                    ---@param items blink.cmp.CompletionItem[]
                    provider.transform_items = function(ctx, items)
                        items = transform_items and transform_items(ctx, items) or items
                        for _, item in ipairs(items) do
                            item.kind = kind_idx or item.kind
                            item.kind_icon = LazyVim.config.icons.kinds[item.kind_name] or item.kind_icon or nil
                        end
                        return items
                    end

                    -- Unset custom prop to pass blink.cmp validation
                    provider.kind = nil
                end
            end

            if vim.g.blink_tab_show == nil then
                vim.g.blink_tab_show = false
            end
            if vim.g.blink_auto_show == nil then
                vim.g.blink_auto_show = true
            end
            opts.keymap["<Tab>"] = {
                function(cmp)
                    if not vim.g.blink_tab_show then
                        return cmp.select_next() or cmp.select_and_accept()
                    end
                    return cmp.select_next() or cmp.show() or cmp.select_and_accept()
                end,
                "fallback",
            }
            require("blink.cmp").setup(opts)

            require("custom-utils.clue_toggle").toggle_map({ "<localleader>u<Tab>" }, {
                name = "Tab Show Blink Completion Menu",
                get = function()
                    return vim.g.blink_tab_show == true
                end,
                set = function(state)
                    vim.g.blink_tab_show = state
                end,
            })
            require("custom-utils.clue_toggle").toggle_map({ "<localleader>uy" }, {
                name = "Auto Show Blink Completion Menu",
                get = function()
                    return vim.g.blink_auto_show == true
                end,
                set = function(state)
                    vim.g.blink_auto_show = state
                end,
            })
        end,
    },
    {
        "nvim-mini/mini.bracketed",
        version = false,
        opts = {
            -- First-level elements are tables describing behavior of a target:
            --
            -- - <suffix> - single character suffix. Used after `[` / `]` in mappings.
            --   For example, with `b` creates `[B`, `[b`, `]b`, `]B` mappings.
            --   Supply empty string `''` to not create mappings.
            --
            -- - <options> - table overriding target options.
            --
            -- See `:h MiniBracketed.config` for more info.

            buffer = { suffix = "", options = {} },
            comment = { suffix = "@", options = { add_to_jumplist = true } },
            conflict = { suffix = "x", options = { add_to_jumplist = true } },
            diagnostic = { suffix = "!", options = {} },
            file = { suffix = "k", options = {} },
            indent = { suffix = "", options = { add_to_jumplist = true } },
            jump = { suffix = "j", options = {} },
            location = { suffix = "l", options = {} },
            oldfile = { suffix = "o", options = {} },
            quickfix = { suffix = "", options = {} },
            treesitter = { suffix = "", options = { add_to_jumplist = true } },
            undo = { suffix = "", options = {} },
            window = { suffix = "v", options = {} },
            yank = { suffix = "r", options = { add_to_jumplist = true } },
        },
    },
    {
        -- NOTE: this needs to be defined last so it picks up on keys defined by plugins above
        "nvim-mini/mini.clue",
        version = false,
        enabled = true,
        config = function(_, opts)
            require("mini.clue").setup(opts)
            require("custom-utils.clue_triggers").setup_lsp_ensure()
        end,
        opts = function()
            local miniclue = require("mini.clue")

            return {
                triggers = {
                    { keys = "'", mode = { "n", "x" } },
                    { keys = "<C-r>", mode = { "i", "c" } },
                    { keys = "<C-t>", desc = "+Tabs", mode = { "n", "x" } },
                    { keys = "<C-w>", desc = "+Windows", mode = { "n", "x" } },
                    { keys = "<C-q>", desc = "+Buffers", mode = { "n", "x" } },
                    { keys = "<C-a>", desc = "+Buffers", mode = { "n", "x" } },
                    { keys = "<C-x>", mode = "i" },
                    { keys = "<Leader>", mode = { "n", "x" } },
                    { keys = "<LocalLeader>", mode = { "n", "x" } },
                    { keys = "Z", mode = { "n", "x" } },
                    { keys = "[", mode = { "n", "x" } },
                    { keys = "]", mode = { "n", "x" } },
                    { keys = "`", mode = { "n", "x" } },
                    { keys = "g", mode = { "n", "x" } },
                    { keys = "z", mode = { "n", "x" } },
                    { keys = "=", mode = { "n", "x" } },
                    { keys = '"', mode = { "n", "x" } },
                    { keys = "cr", desc = "Change Replace", mode = { "n" } },
                },

                clues = {
                    miniclue.gen_clues.square_brackets(),
                    miniclue.gen_clues.builtin_completion(),
                    miniclue.gen_clues.g(),
                    miniclue.gen_clues.marks(),
                    miniclue.gen_clues.registers(),
                    miniclue.gen_clues.windows(),
                    miniclue.gen_clues.z(),
                    { keys = "<C-a>m", desc = "+Move Buffer", mode = { "n", "x" } },
                    { keys = "<C-q>m", desc = "+Move Buffer", mode = { "n", "x" } },
                    { keys = "<C-t>m", desc = "+Move Tab", mode = { "n", "x" } },
                    { keys = "<C-w>m", desc = "+Move Window", mode = { "n", "x" } },
                    { keys = "<localleader><localleader>", desc = "+Ctrl", mode = { "n", "x" } },
                    { keys = "<localleader>t", desc = "+Tabs", mode = { "n", "x" } },
                    { keys = "<localleader>tm", desc = "+Move Tab", mode = { "n", "x" } },
                    { keys = "<localleader>K", desc = "+LSP Buffer", mode = { "n", "x" } },
                    { keys = "<localleader>N", desc = "+Nvim Raw", mode = { "n", "x" } },
                    { keys = "<localleader>Q", desc = "+Quick", mode = { "n", "x" } },
                    { keys = "<localleader>W", desc = "+Save", mode = { "n", "x" } },
                    { keys = "<localleader>a", desc = "+Actions", mode = { "n", "x" } },
                    { keys = "<localleader>b", desc = "+Buffers", mode = "n" },
                    { keys = "<localleader>bm", desc = "+Move Buffer", mode = { "n", "x" } },
                    { keys = "<localleader>d", desc = "+Diff Tools", mode = { "n", "x" } },
                    { keys = "<localleader>f", desc = "+Fuzzy", mode = { "n", "x" } },
                    { keys = "<localleader>g", desc = "+Git", mode = { "n", "x" } },
                    { keys = "<localleader>h", desc = "+Hunk", mode = { "n", "x" } },
                    { keys = "<localleader>j", desc = "+Copy Store", mode = { "n", "x" } },
                    { keys = "<localleader>k", desc = "+Language Tools", mode = { "n", "x" } },
                    { keys = "<localleader>n", desc = "+Nvim", mode = { "n", "x" } },
                    { keys = "<localleader>R", desc = "+Replace Text", mode = { "n", "x" } },
                    { keys = "<localleader>o", desc = "+Diffview", mode = { "n", "x" } },
                    { keys = "<localleader>r", desc = "+Remark", mode = { "n", "x" } },
                    { keys = "<localleader>u", desc = "+UI", mode = { "n", "x" } },
                    { keys = "<localleader>w", desc = "+Windows", mode = { "n", "x" } },
                    { keys = "<localleader>wm", desc = "+Move Window", mode = { "n", "x" } },
                    { keys = "<localleader>z", desc = "+Session", mode = { "n", "x" } },
                    { keys = "=z", desc = "+Formatters", mode = { "n", "x" } },
                    { keys = "<localleader>Z", desc = "+File", mode = { "n", "x" } },
                    { keys = "Z", desc = "+File", mode = { "n", "x" } },
                    { keys = "cr", desc = "+Replace word", mode = { "n" } },
                    { keys = "gc", desc = "+Comment", mode = { "n" } },
                    { keys = "gh", desc = "+Hunk", mode = { "n", "x" } },
                    { keys = "gha", desc = "+Change Base", mode = { "n" } },
                    { keys = "ghf", desc = "+File", mode = { "n", "x" } },
                    { keys = "gs", desc = "+Surround", mode = { "n", "x" } },
                    { keys = "gm", desc = "+Modify Code", mode = { "n", "x" } },
                },
                --
                -- Clue window settings
                window = {
                    -- Floating window config
                    config = function(buf_id)
                        local lines = vim.api.nvim_buf_get_lines(buf_id, 0, -1, false)

                        -- local buffer_grid_config = require("custom-utils.buffer_numbers").clue_grid_window_config(buf_id, lines)
                        -- if buffer_grid_config then
                        --     return buffer_grid_config
                        -- end

                        local content_width = 0
                        for _, line in ipairs(lines) do
                            content_width = math.max(content_width, vim.fn.strdisplaywidth(line))
                        end

                        local has_statusline = vim.o.laststatus > 0
                        local has_tabline = vim.o.showtabline == 2 or (vim.o.showtabline == 1 and #vim.api.nvim_list_tabpages() > 1)
                        local avail_height = vim.o.lines - vim.o.cmdheight - (has_tabline and 1 or 0) - (has_statusline and 1 or 0) - 2

                        local height = math.max(1, math.min(math.max(#lines, 4), math.floor(0.75 * vim.o.lines), avail_height))
                        local is_scrollable = height < #lines

                        return {
                            width = math.max(30, math.min(content_width + 1, 60)),
                            height = height,
                            border = "rounded",
                            title_pos = "left",
                            footer = is_scrollable and "  <C-d>/<C-u> ▼/▲  " or nil,
                            footer_pos = is_scrollable and "center" or nil,
                        }
                    end,

                    -- Delay before showing clue window
                    delay = 0,

                    -- Keys to scroll inside the clue window
                    scroll_down = "<C-d>",
                    scroll_up = "<C-u>",
                },
            }
        end,
    },
}
