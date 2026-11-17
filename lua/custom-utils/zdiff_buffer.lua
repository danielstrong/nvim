-- Wrapper around zdiff.nvim (post-rewrite main branch) that adds:
--   * one key to open and close the diff
--   * every file but the one being edited collapsed on open, with one key to
--     expand/collapse them all
--   * landing on the line you were editing
--   * an "unstaged" mode that diffs the worktree against the index, and a
--     "staged" mode that diffs HEAD against the index
--   * staged/unstaged signs and hunk labels in the HEAD view, and a sign plus
--     staged/unstaged line counts on file headers in the HEAD and branch views
--   * staging/unstaging/resetting the hunk (or file) under the cursor
--   * a gitui-style "simple colors" mode (green/red text, no syntax highlighting)
--
-- zdiff has no public extension API, so this leans on: zdiff._sessions,
-- zdiff.git.changes/patch, zdiff.render.render, zdiff.model.toggle_file,
-- zdiff.session.render and the session's model/rendered (sources, file_at_line,
-- file_lines, patch_rows) fields and render/refresh/cursor methods.

local M = {}

-- ':' is not allowed in git ref names, so this base can never shadow a real ref.
local UNSTAGED = ":unstaged"
-- zdiff loads a file's patch with `git diff --unified=3 <target> -- <path>`. With
-- no commit on that command line git compares the worktree against the index, so
-- an option with no visible effect stands in for the target in unstaged mode.
local INDEX_TARGET = "--no-ext-diff"
-- Staged mode: `git diff --unified=3 --cached -- <path>` compares HEAD to the index.
local STAGED = ":staged"
local STAGED_TARGET = "--cached"

local function git_run(root, args, stdin)
    local argv = { "git", "-C", root }
    vim.list_extend(argv, args)
    local result = vim.system(argv, { text = false, stdin = stdin }):wait()
    if result.code ~= 0 then
        return nil, vim.trim(result.stderr or "")
    end
    return result.stdout or ""
end

local function split_nul(output)
    local parts = vim.split(output, "\0", { plain = true })
    if parts[#parts] == "" then
        table.remove(parts)
    end
    return parts
end

---Parse `git diff --numstat -z` output into per-path line counts.
---@return table<string, {additions: integer, deletions: integer}>
local function parse_numstat(output)
    local stats = {}
    local parts = split_nul(output)
    local i = 1
    while i <= #parts do
        local additions, deletions, path = parts[i]:match("^([^\t]*)\t([^\t]*)\t(.*)$")
        i = i + 1
        if path == "" then
            -- rename: old and new paths follow as their own fields
            path = parts[i + 1]
            i = i + 2
        end
        if path then
            stats[path] = { additions = tonumber(additions) or 0, deletions = tonumber(deletions) or 0 }
        end
    end
    return stats
end

local function count_lines(path)
    local file = io.open(path, "r")
    if not file then
        return 0
    end
    local count = 0
    for _ in file:lines() do
        count = count + 1
    end
    file:close()
    return count
end

---Same shape as zdiff.git.changes(), but for worktree-vs-index (unstaged) or,
---with `staged`, HEAD-vs-index changes.
local function index_changes(root, staged)
    local diff = staged and { "diff", "--cached" } or { "diff" }
    local stats_out, status_out, err
    local untracked_out = ""
    stats_out, err = git_run(root, vim.list_extend(vim.list_slice(diff), { "--numstat", "-z" }))
    if not stats_out then
        return nil, err
    end
    status_out, err = git_run(root, vim.list_extend(vim.list_slice(diff), { "--name-status", "-z" }))
    if not status_out then
        return nil, err
    end
    if not staged then
        untracked_out, err = git_run(root, { "ls-files", "--others", "--exclude-standard", "-z" })
        if not untracked_out then
            return nil, err
        end
    end

    local stats = parse_numstat(stats_out)

    local files = {}
    local parts = split_nul(status_out)
    local i = 1
    while i <= #parts do
        local status = parts[i]:sub(1, 1)
        local old_path, path
        if status == "R" or status == "C" then
            old_path, path = parts[i + 1], parts[i + 2]
            i = i + 3
        else
            path = parts[i + 1]
            i = i + 2
        end
        if path then
            local counts = stats[path] or {}
            table.insert(files, {
                path = path,
                old_path = old_path,
                status = status,
                additions = counts.additions or 0,
                deletions = counts.deletions or 0,
            })
        end
    end

    for _, path in ipairs(split_nul(untracked_out)) do
        table.insert(files, {
            path = path,
            status = "?",
            additions = count_lines(root .. "/" .. path),
            deletions = 0,
        })
    end

    table.sort(files, function(a, b)
        return a.path < b.path
    end)
    if staged then
        return { root = root, base = STAGED, target = STAGED_TARGET, files = files }
    end
    return { root = root, base = UNSTAGED, target = INDEX_TARGET, files = files }
end

-- Staged/unstaged state ------------------------------------------------------
--
-- The HEAD view diffs HEAD -> worktree, which mixes staged and unstaged edits.
-- Each +/- line is labelled by checking it against the two halves of that diff:
--   * an added line (worktree line N) is unstaged when `git diff` (index ->
--     worktree) also adds worktree line N, otherwise it is already staged
--   * a deleted line (HEAD line M) is staged when `git diff --cached` (HEAD ->
--     index) also deletes HEAD line M, otherwise the deletion is unstaged
-- Both diffs use --unified=0 so their hunks hold only changed lines; the same
-- hunks are what staging/unstaging feed to `git apply --cached --unidiff-zero`.

local SIGN = "▎"
local stage_ns = vim.api.nvim_create_namespace("custom_zdiff_stage")
local row_ns = vim.api.nvim_create_namespace("custom_zdiff_rows")

local function warn(message)
    vim.notify("[zdiff] " .. message, vim.log.levels.WARN)
end

local escapes = { a = "\a", b = "\b", t = "\t", n = "\n", v = "\v", f = "\f", r = "\r", ['"'] = '"', ["\\"] = "\\" }

---Undo git's C-style quoting of unusual path names.
local function unquote(text)
    return (text:sub(2, -2)
        :gsub("\\(%d%d%d)", function(octal)
            return string.char(tonumber(octal, 8))
        end)
        :gsub("\\(.)", escapes))
end

---Path from a `--- a/x` / `+++ b/x` header value (nil for /dev/null).
local function parse_path(text)
    if text == "/dev/null" then
        return nil
    end
    if text:sub(1, 1) == '"' then
        text = unquote(text)
    else
        -- git appends a tab to names containing spaces
        text = text:gsub("\t$", "")
    end
    return (text:gsub("^[ab]/", ""))
end

---Parse raw `git diff` output, keeping raw hunk lines so they can be re-applied.
---@return {path?: string, header: string[], hunks: {old_start: integer, old_count: integer, new_start: integer, new_count: integer, lines: string[]}[]}[]
local function parse_diff(output)
    local files, file, hunk = {}, nil, nil
    for _, line in ipairs(vim.split(output, "\n", { plain = true })) do
        if vim.startswith(line, "diff --git ") then
            file, hunk = { header = { line }, hunks = {} }, nil
            table.insert(files, file)
        elseif file then
            local old_start, old_count, new_start, new_count = line:match("^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@")
            if old_start then
                hunk = {
                    old_start = tonumber(old_start),
                    old_count = tonumber(old_count) or 1,
                    new_start = tonumber(new_start),
                    new_count = tonumber(new_count) or 1,
                    lines = {},
                }
                table.insert(file.hunks, hunk)
            elseif hunk then
                if line ~= "" then
                    table.insert(hunk.lines, line)
                end
            else
                table.insert(file.header, line)
                local old, new = line:match("^%-%-%- (.*)$"), line:match("^%+%+%+ (.*)$")
                if old then
                    file.path = parse_path(old)
                elseif new then
                    file.path = parse_path(new) or file.path
                end
            end
        end
    end
    return files
end

---Arguments for a zero-context diff whose output `git apply` can consume.
local function diff_args(extra, paths)
    local args = {
        "-c",
        "core.quotepath=false",
        "diff",
        "--no-color",
        "--no-ext-diff",
        "--src-prefix=a/",
        "--dst-prefix=b/",
        "--unified=0",
    }
    vim.list_extend(args, extra or {})
    if paths then
        table.insert(args, "--")
        vim.list_extend(args, paths)
    end
    return args
end

local function file_paths(file)
    local paths = {}
    if file.old_path then
        table.insert(paths, file.old_path)
    end
    table.insert(paths, file.path)
    return paths
end

---Per-path sets of unstaged added lines (worktree numbers) and staged deleted
---lines (HEAD numbers). Cached on the model, which zdiff replaces on refresh.
---@return {added: table<string, table<integer, true>>, deleted: table<string, table<integer, true>>}|nil
local function stage_labels(model)
    if model._custom_stage_labels ~= nil then
        return model._custom_stage_labels or nil
    end
    local unstaged, err = git_run(model.root, diff_args())
    local staged
    if unstaged then
        staged, err = git_run(model.root, diff_args({ "--cached" }))
    end
    if not unstaged or not staged then
        model._custom_stage_labels = false
        warn("could not read staged state: " .. (err or "unknown error"))
        return nil
    end

    local function collect(output, prefix, start_field)
        local by_path = {}
        for _, file in ipairs(parse_diff(output)) do
            if file.path then
                local set = by_path[file.path] or {}
                for _, hunk in ipairs(file.hunks) do
                    local lnum = hunk[start_field]
                    for _, line in ipairs(hunk.lines) do
                        if line:sub(1, 1) == prefix then
                            set[lnum] = true
                            lnum = lnum + 1
                        end
                    end
                end
                by_path[file.path] = set
            end
        end
        return by_path
    end

    local labels = {
        added = collect(unstaged, "+", "new_start"),
        deleted = collect(staged, "-", "old_start"),
    }
    model._custom_stage_labels = labels
    return labels
end

---Per-path staged (HEAD -> index) and unstaged (index -> worktree) line counts.
---Cached on the model, which zdiff replaces on refresh.
---@return {staged: table<string, {additions: integer, deletions: integer}>, unstaged: table<string, {additions: integer, deletions: integer}>}|nil
local function file_states(model)
    if model._custom_file_states ~= nil then
        return model._custom_file_states or nil
    end
    local unstaged, err = git_run(model.root, { "diff", "--numstat", "-z" })
    local staged
    if unstaged then
        staged, err = git_run(model.root, { "diff", "--cached", "--numstat", "-z" })
    end
    if not unstaged or not staged then
        model._custom_file_states = false
        warn("could not read staged state: " .. (err or "unknown error"))
        return nil
    end
    local states = { staged = parse_numstat(staged), unstaged = parse_numstat(unstaged) }
    model._custom_file_states = states
    return states
end

local function link_highlight(name, candidates)
    for _, target in ipairs(candidates) do
        if vim.fn.hlexists(target) == 1 then
            vim.api.nvim_set_hl(0, name, { link = target })
            return
        end
    end
end

local function define_highlights()
    -- "GitSign" in the names makes snacks.statuscolumn put these in the git sign
    -- slot, the same place gitsigns shows them in source buffers.
    link_highlight("ZdiffGitSignsAdd", { "GitSignsAdd", "Added", "DiffAdd" })
    link_highlight("ZdiffGitSignsDelete", { "GitSignsDelete", "Removed", "DiffDelete" })
    link_highlight("ZdiffGitSignsStagedAdd", { "GitSignsStagedAdd", "Comment" })
    link_highlight("ZdiffGitSignsStagedDelete", { "GitSignsStagedDelete", "Comment" })
    -- file header signs: whole file unstaged / staged / a mix of both
    link_highlight("ZdiffGitSignsChange", { "GitSignsChange", "Changed", "DiffChange" })
    link_highlight("ZdiffGitSignsStagedChange", { "GitSignsStagedChange", "Comment" })
    link_highlight("ZdiffGitSignsPartial", { "DiagnosticInfo" })
end

---Sign and staged/unstaged line counts on each file header line, so the state
---shows while files are collapsed.
local function decorate_headers(buf, model, rendered)
    local states = file_states(model)
    if not states then
        return
    end
    for line, file_index in pairs(rendered.file_lines) do
        local file = model.files[file_index]
        local staged = states.staged[file.path]
        local unstaged = states.unstaged[file.path]
        if file.status == "?" then
            -- untracked files are not in `git diff`; all of their lines are unstaged
            unstaged = { additions = file.additions, deletions = 0 }
        end

        local group
        if staged and unstaged then
            group = "ZdiffGitSignsPartial"
        elseif staged then
            group = "ZdiffGitSignsStagedChange"
        elseif unstaged then
            group = "ZdiffGitSignsChange"
        end
        if group then
            local chunks = { { "  (", "Comment" } }
            if staged then
                table.insert(chunks, { string.format("staged +%d -%d", staged.additions, staged.deletions), "DiagnosticOk" })
            end
            if staged and unstaged then
                table.insert(chunks, { " · ", "Comment" })
            end
            if unstaged then
                table.insert(chunks, { string.format("unstaged +%d -%d", unstaged.additions, unstaged.deletions), "DiagnosticWarn" })
            end
            table.insert(chunks, { ")", "Comment" })
            vim.api.nvim_buf_set_extmark(buf, stage_ns, line - 1, 0, {
                sign_text = SIGN,
                sign_hl_group = group,
                priority = 10,
                virt_text = chunks,
                virt_text_pos = "eol",
            })
        end
    end
end

---Draw staged/unstaged file header info (HEAD and branch views) and per-line
---signs and hunk labels (HEAD view only).
local function decorate(session)
    local buf = session.buf
    vim.api.nvim_buf_clear_namespace(buf, stage_ns, 0, -1)
    local model, rendered = session.model, session.rendered
    -- in the staged/unstaged views every file is already all one state
    if model.base == UNSTAGED or model.base == STAGED or not rendered then
        return
    end
    define_highlights()
    decorate_headers(buf, model, rendered)
    if model.base ~= "" then
        return
    end

    local labels
    for file_index, file in ipairs(model.files) do
        local hunk_rows = file.expanded and file.patch and rendered.patch_rows[file_index]
        if hunk_rows then
            labels = labels or stage_labels(model)
            if not labels then
                return
            end
            local added = labels.added[file.path] or {}
            local deleted = labels.deleted[file.path] or {}

            for hunk_index, hunk in ipairs(file.patch) do
                local rows = hunk_rows[hunk_index]
                local staged, unstaged = 0, 0
                for line_index, line in ipairs(hunk.lines) do
                    local is_staged
                    if line.kind == "add" then
                        is_staged = file.status ~= "?" and not added[line.new_line]
                    elseif line.kind == "delete" then
                        is_staged = deleted[line.old_line] == true
                    end
                    if is_staged ~= nil then
                        if is_staged then
                            staged = staged + 1
                        else
                            unstaged = unstaged + 1
                        end
                        local group = (is_staged and "ZdiffGitSignsStaged" or "ZdiffGitSigns") .. (line.kind == "add" and "Add" or "Delete")
                        vim.api.nvim_buf_set_extmark(buf, stage_ns, rows[line_index] - 1, 0, {
                            sign_text = SIGN,
                            sign_hl_group = group,
                            priority = 10,
                        })
                    end
                end

                local text, group
                if staged > 0 and unstaged > 0 then
                    text, group = string.format("partially staged (%d staged, %d unstaged)", staged, unstaged), "DiagnosticInfo"
                elseif staged > 0 then
                    text, group = "staged", "DiagnosticOk"
                elseif unstaged > 0 then
                    text, group = "unstaged", "DiagnosticWarn"
                end
                if text and rows[1] then
                    -- the @@ header sits on the row above the hunk's first line
                    vim.api.nvim_buf_set_extmark(buf, stage_ns, rows[1] - 2, 0, {
                        virt_text = { { "  " .. text, group } },
                        virt_text_pos = "eol",
                    })
                end
            end
        end
    end
end

-- Simple colors mode -----------------------------------------------------------
--
-- Like gitui: no treesitter syntax highlighting, context lines in the normal
-- text color, added lines with a green foreground and deleted lines with a red
-- foreground (instead of zdiff's DiffAdd/DiffDelete backgrounds). Syntax mode is
-- the default; set vim.g.zdiff_simple_colors = true to start in simple colors
-- mode. Toggle with M.toggle_colors().
--
-- The toggle is remembered in vim.g.ZDIFF_SIMPLE_COLORS (1/0): all-caps globals
-- are saved to ShaDa (needs `!` in 'shada', which is the default). ShaDa loads
-- after init.lua, so only read it lazily. Once saved it wins over
-- vim.g.zdiff_simple_colors; `:unlet g:ZDIFF_SIMPLE_COLORS | wshada!` resets it.

local function simple_colors()
    local saved = vim.g.ZDIFF_SIMPLE_COLORS
    if saved ~= nil then
        return saved ~= 0
    end
    return vim.g.zdiff_simple_colors == true
end

local simple_groups = {
    DiffAdd = "ZdiffSimpleAdd",
    DiffDelete = "ZdiffSimpleDelete",
}

---Syntax mode: zdiff only paints DiffAdd/DiffDelete behind the text, so give
---each added/deleted row a full-width line highlight.
local function decorate_rows(session)
    local buf = session.buf
    vim.api.nvim_buf_clear_namespace(buf, row_ns, 0, -1)
    local model, rendered = session.model, session.rendered
    if simple_colors() or not rendered then
        return
    end
    for file_index, hunk_rows in pairs(rendered.patch_rows) do
        local patch = model.files[file_index].patch or {}
        for hunk_index, rows in pairs(hunk_rows) do
            for line_index, line in ipairs(patch[hunk_index].lines) do
                local group = line.kind == "add" and "DiffAdd" or line.kind == "delete" and "DiffDelete" or nil
                if group and rows[line_index] then
                    vim.api.nvim_buf_set_extmark(buf, row_ns, rows[line_index] - 1, 0, {
                        line_hl_group = group,
                    })
                end
            end
        end
    end
end

-- Prefer the treesitter diff groups, then Diagnostic Ok/Error (usually a
-- colorscheme's bright green/red), then Added/Removed.
local function define_simple_highlights()
    link_highlight("ZdiffSimpleAdd", { "@diff.plus", "DiagnosticOk", "Added", "GitSignsAdd" })
    link_highlight("ZdiffSimpleDelete", { "@diff.minus", "DiagnosticError", "Removed", "GitSignsDelete" })
    -- unchanged lines; `default` keeps a colorscheme override (see colorscheme.lua)
    vim.api.nvim_set_hl(0, "ZdiffSimpleContext", { link = "Normal", default = true })
end

local patched = false

local function patch_zdiff()
    if patched then
        return
    end
    patched = true

    -- syntax mode only; the session looks this up on every render
    local syntax = require("zdiff.syntax")
    local syntax_highlights = syntax.highlights
    syntax.highlights = function(...)
        if simple_colors() then
            return {}
        end
        return syntax_highlights(...)
    end

    local Session = require("zdiff.session")
    local session_render = Session.render
    Session.render = function(self)
        session_render(self)
        local rows_ok, rows_err = pcall(decorate_rows, self)
        if not rows_ok then
            warn("could not draw diff rows: " .. tostring(rows_err))
        end
        local ok, err = pcall(decorate, self)
        if not ok then
            warn("could not draw staged state: " .. tostring(err))
        end
    end

    -- also covers ZdiffRefresh, which reloads through git.changes(root, base)
    local git = require("zdiff.git")
    local changes = git.changes
    git.changes = function(root, base)
        if base == UNSTAGED or base == STAGED then
            return index_changes(root, base == STAGED)
        end
        return changes(root, base)
    end

    local renderer = require("zdiff.render")
    local render = renderer.render
    renderer.render = function(model)
        local rendered = render(model)
        if model.base == UNSTAGED then
            rendered.lines[1] = "Unstaged changes"
        elseif model.base == STAGED then
            rendered.lines[1] = "Staged changes"
        end
        if simple_colors() then
            -- background-colored +/- lines (and header counts) become foreground-only
            define_simple_highlights()
            for _, highlight in ipairs(rendered.highlights) do
                highlight.group = simple_groups[highlight.group] or highlight.group
            end
            for file_index, hunk_rows in pairs(rendered.patch_rows) do
                local patch = model.files[file_index].patch or {}
                for hunk_index, rows in pairs(hunk_rows) do
                    for line_index, line in ipairs(patch[hunk_index].lines) do
                        if line.kind ~= "add" and line.kind ~= "delete" and rows[line_index] then
                            table.insert(rendered.highlights, {
                                line = rows[line_index],
                                group = "ZdiffSimpleContext",
                                start_col = 0,
                                end_col = -1,
                            })
                        end
                    end
                end
            end
        end
        return rendered
    end
end

local function session_for(buf)
    for _, session in pairs(require("zdiff")._sessions) do
        if session.buf == buf then
            return session
        end
    end
end

local function find_zdiff_win()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "zdiff" then
            return win
        end
    end
end

---@return string|nil path absolute path of the current file
---@return number|nil lnum cursor line
local function source_position()
    local buf = vim.api.nvim_get_current_buf()
    if vim.bo[buf].buftype ~= "" then
        return
    end
    local path = vim.api.nvim_buf_get_name(buf)
    if path == "" then
        return
    end
    return path, vim.api.nvim_win_get_cursor(0)[1]
end

---Expand (or collapse) every file in the session, which must be the current buffer.
---@param expand boolean
local function set_all_expanded(session, expand)
    local model = require("zdiff.model")
    local git = require("zdiff.git")
    local state = session.model
    local load_patch = function(file)
        return git.patch(state.root, state.target, file)
    end

    local changed, failed = false, {}
    for idx, file in ipairs(state.files) do
        if (file.expanded or false) ~= expand then
            local ok, err = model.toggle_file(state, idx, load_patch)
            if ok then
                changed = true
            else
                table.insert(failed, file.path .. ": " .. (err or "unknown error"))
            end
        end
    end

    if changed then
        local position = session:cursor_position()
        session:render()
        session:restore_cursor(position)
    end
    if #failed > 0 then
        vim.notify("[zdiff] could not " .. (expand and "expand" or "collapse") .. ":\n" .. table.concat(failed, "\n"), vim.log.levels.WARN)
    end
end

---Expand `path`'s file if it is in the diff and collapsed, then put the cursor
---on the diff line closest to `lnum` of it, falling back to the file's header line.
---@param path string absolute path
---@param lnum number line in the source file
local function jump_to_source(session, path, lnum)
    local root = vim.uv.fs_realpath(session.model.root) or session.model.root
    local real = vim.uv.fs_realpath(path) or path
    local prefix = root .. "/"
    if real:sub(1, #prefix) ~= prefix then
        return
    end
    local rel = real:sub(#prefix + 1)

    local state = session.model
    for idx, file in ipairs(state.files) do
        if file.path == rel and not file.expanded then
            local ok, err = require("zdiff.model").toggle_file(state, idx, function(f)
                return require("zdiff.git").patch(state.root, state.target, f)
            end)
            if ok then
                session:render()
            else
                warn("could not expand " .. rel .. ": " .. (err or "unknown error"))
            end
            break
        end
    end

    local rendered = session.rendered
    local best, best_distance, header
    for line, source in pairs(rendered.sources) do
        if source.path == rel then
            if rendered.file_lines[line] then
                header = line
            -- deleted lines carry an old-side line number, a different coordinate space
            elseif not source.deleted and source.line then
                local distance = math.abs(source.line - lnum)
                if not best or distance < best_distance or (distance == best_distance and line < best) then
                    best, best_distance = line, distance
                end
            end
        end
    end

    local target = best or header
    if target then
        vim.api.nvim_win_set_cursor(0, { target, 0 })
        vim.cmd("normal! zz")
    end
end

-- window -> buffer it showed before zdiff took it over
local previous = {}

---@param base? string zdiff base: nil/"" for uncommitted, a ref, UNSTAGED or STAGED
local function open(base)
    patch_zdiff()
    local win = vim.api.nvim_get_current_win()
    local buf = vim.api.nvim_get_current_buf()
    local path, lnum = source_position()
    local current = session_for(buf)
    if current and current.rendered then
        -- switching views: stay on the same file/line
        local position = current:cursor_position()
        if position and position.path then
            path, lnum = current.model.root .. "/" .. position.path, position.source_line or 1
        end
    end

    require("zdiff").open(base)
    local session = session_for(vim.api.nvim_get_current_buf())
    if not session then
        return -- not a repo / bad ref; zdiff already reported it
    end
    if vim.bo[buf].filetype ~= "zdiff" then
        previous[win] = buf
    end

    -- files start collapsed except the one being edited; z<Tab> expands/collapses them all
    if path and lnum then
        jump_to_source(session, path, lnum)
    end
end

local function close(win)
    local prev = previous[win]
    previous[win] = nil
    if prev and vim.api.nvim_buf_is_valid(prev) then
        vim.api.nvim_win_set_buf(win, prev)
    else
        vim.api.nvim_win_call(win, function()
            vim.cmd("enew")
        end)
    end

    -- drop sessions nothing is showing, so the next open starts fresh
    for _, session in pairs(require("zdiff")._sessions) do
        if session:is_valid() and #vim.fn.win_findbuf(session.buf) == 0 then
            vim.api.nvim_buf_delete(session.buf, { force = true })
        end
    end
end

---Open a zdiff view. If zdiff is already showing in this tab, close it when it
---is the same view, otherwise switch that window to the requested view.
---@param base_ref? string git ref to diff against. nil compares against HEAD.
---@param opts? {unstaged?: boolean, staged?: boolean} unstaged: worktree vs index; staged: HEAD vs index
function M.toggle(base_ref, opts)
    opts = opts or {}
    local base = opts.unstaged and UNSTAGED or opts.staged and STAGED or base_ref or ""
    local win = find_zdiff_win()
    if win then
        local shown = (vim.b[vim.api.nvim_win_get_buf(win)].zdiff or {}).base or ""
        if shown == base then
            close(win)
            return
        end
        vim.api.nvim_set_current_win(win)
    end
    open(base)
end

---Expand every file if any is collapsed, otherwise collapse them all.
function M.toggle_all()
    local session = session_for(vim.api.nvim_get_current_buf())
    if not session or not session.rendered then
        return
    end
    local any_collapsed = vim.iter(session.model.files):any(function(file)
        return not file.expanded
    end)
    set_all_expanded(session, any_collapsed)
end

---Close the zdiff buffer in the current window.
function M.close()
    close(vim.api.nvim_get_current_win())
end

local yank_ns = vim.api.nvim_create_namespace("zdiff_yank_flash")

local function flash(buf, lo, hi)
    for lnum = lo - 1, hi - 1 do
        vim.api.nvim_buf_set_extmark(buf, yank_ns, lnum, 0, { end_row = lnum + 1, hl_group = "DiffAdd", hl_eol = true })
    end
    vim.defer_fn(function()
        if vim.api.nvim_buf_is_valid(buf) then
            vim.api.nvim_buf_clear_namespace(buf, yank_ns, 0, -1)
        end
    end, 250)
end

---Copy `path[:lines]` for the diff line(s) under the cursor / visual selection.
---Normal mode copies just the file path (like <localleader>y in regular buffers);
---visual mode adds the source line range. Paths are made relative to cwd, and a
---selection spanning several files yields one entry per file, newline separated.
---Deleted lines are skipped since their numbers refer to the old file.
---@param opts? {absolute?: boolean}
function M.yank_location(opts)
    opts = opts or {}
    local buf = vim.api.nvim_get_current_buf()
    local session = session_for(buf)
    if not session or not session.rendered then
        return
    end

    local mode = vim.fn.mode()
    local visual = mode == "v" or mode == "V" or mode == "\22"
    local cur = vim.fn.line(".")
    local lo, hi = cur, cur
    if visual then
        local other = vim.fn.line("v")
        lo, hi = math.min(cur, other), math.max(cur, other)
    end

    local order, ranges = {}, {}
    local rendered = session.rendered
    for lnum = lo, hi do
        local source = rendered.sources[lnum]
        local file_index = rendered.file_at_line[lnum]
        local path = (source and source.path) or (file_index and session.model.files[file_index].path)
        if path then
            if not ranges[path] then
                ranges[path] = {}
                table.insert(order, path)
            end
            local is_header = rendered.file_lines[lnum] ~= nil
            if visual and source and source.line and not source.deleted and not is_header then
                local r = ranges[path]
                r.lo = math.min(r.lo or source.line, source.line)
                r.hi = math.max(r.hi or source.line, source.line)
            end
        end
    end

    if visual then
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
    end
    if #order == 0 then
        vim.notify("[zdiff] no file at cursor", vim.log.levels.WARN)
        return
    end

    local entries = {}
    for _, path in ipairs(order) do
        local full = session.model.root .. "/" .. path
        local text = opts.absolute and full or vim.fn.fnamemodify(full, ":.")
        local r = ranges[path]
        if r.lo then
            text = text .. ":" .. (r.lo == r.hi and r.lo or (r.lo .. "-" .. r.hi))
        end
        table.insert(entries, text)
    end

    local text = table.concat(entries, "\n")
    vim.fn.setreg("+", text)
    flash(buf, lo, hi)
    vim.notify("Copied: " .. text)
end

---Show staged and unstaged changes together (vs HEAD), from any view.
function M.show_all()
    if ((vim.b.zdiff or {}).base or "") ~= "" then
        open()
    end
end

---Switch between the staged and unstaged views (from any other view, go to unstaged).
function M.toggle_staged()
    local base = (vim.b.zdiff or {}).base or ""
    open(base == UNSTAGED and STAGED or UNSTAGED)
end

---Switch between simple colors (green/red text, no syntax) and syntax highlighting,
---re-rendering every open zdiff buffer.
function M.toggle_colors()
    -- number, not boolean: ShaDa round-trips numbers reliably; saved on exit
    vim.g.ZDIFF_SIMPLE_COLORS = simple_colors() and 0 or 1
    patch_zdiff()
    for _, session in pairs(require("zdiff")._sessions) do
        if session:is_valid() and session.rendered then
            local current = session:is_current()
            local position = current and session:cursor_position()
            session:render()
            if current then
                session:restore_cursor(position)
            end
        end
    end
    vim.notify("[zdiff] " .. (simple_colors() and "simple colors" or "syntax highlighting"))
end

---Hook zdiff before its first render. Call from the zdiff FileType autocmd so
---plain `:Zdiff` gets the staged-state decorations too.
function M.attach()
    patch_zdiff()
end

---@return table|nil file
---@return table|nil hunk zdiff hunk under the cursor, nil on the file header line
---@return string|nil err
local function hunk_at_cursor(session)
    local line = vim.api.nvim_win_get_cursor(0)[1]
    local rendered = session.rendered
    local file_index = rendered.file_at_line[line]
    if not file_index then
        return nil, nil, "no file under cursor"
    end
    local file = session.model.files[file_index]
    if rendered.file_lines[line] then
        return file
    end
    for hunk_index, rows in pairs(rendered.patch_rows[file_index] or {}) do
        if line >= rows[1] - 1 and line <= rows[#rows] then
            return file, file.patch[hunk_index]
        end
    end
    return nil, nil, "no hunk under cursor"
end

local function parse_range(header)
    local old_start, old_count, new_start, new_count = header:match("^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@")
    if not old_start then
        return nil
    end
    return {
        old_start = tonumber(old_start),
        old_count = tonumber(old_count) or 1,
        new_start = tonumber(new_start),
        new_count = tonumber(new_count) or 1,
    }
end

---Line span of a hunk side. A zero-count side sits between `start` and
---`start + 1`, so it touches both: an insertion after a file's last line (or
---before its first) must still match the hunk whose context ends (or starts) there.
local function span(start, count)
    if count == 0 then
        return start, start + 1
    end
    return start, start + count - 1
end

local function overlaps(start_a, count_a, start_b, count_b)
    local lo_a, hi_a = span(start_a, count_a)
    local lo_b, hi_b = span(start_b, count_b)
    return lo_a <= hi_b and lo_b <= hi_a
end

---A diff header with any rename/copy turned into a plain edit of the new path.
---Applied in reverse (unstaging), a rename header would also move the file back
---to its old path in the index, not just undo the chosen hunks.
local function patch_header(header)
    local plus
    for _, line in ipairs(header) do
        if vim.startswith(line, "+++ ") then
            plus = line
        end
    end
    local renamed = vim.iter(header):any(function(line)
        return line:match("^rename from ") or line:match("^copy from ")
    end)
    if not renamed or not plus or plus == "+++ /dev/null" then
        return vim.list_slice(header)
    end

    -- e.g. `b/new.lua` or `"b/odd\tname"` (git appends a tab to names with spaces)
    local new_side = plus:sub(5)
    local old_side = new_side:gsub('^("?)b/', "%1a/")
    local out = {}
    for _, line in ipairs(header) do
        if vim.startswith(line, "diff --git ") then
            table.insert(out, "diff --git " .. old_side:gsub("\t$", "") .. " " .. new_side:gsub("\t$", ""))
        elseif vim.startswith(line, "--- ") then
            table.insert(out, "--- " .. old_side)
        elseif not (line:match("^similarity index ") or line:match("^dissimilarity index ") or line:match("^rename ") or line:match("^copy ")) then
            table.insert(out, line)
        end
    end
    return out
end

---Build a patch from a subset of a file's zero-context hunks. Each hunk's `fixed`
---side ("old" or "new") is correct as git printed it; the other side is
---recomputed as if only the chosen hunks existed, since --unidiff-zero places
---hunks by that side's line numbers.
local function build_patch(diff, hunks, fixed)
    local out = patch_header(diff.header)
    local offset = 0
    for _, hunk in ipairs(hunks) do
        local old_start, old_count, new_start, new_count = hunk.old_start, hunk.old_count, hunk.new_start, hunk.new_count
        if fixed == "old" then
            new_start = old_start + offset + (old_count == 0 and 1 or 0) - (new_count == 0 and 1 or 0)
            offset = offset + new_count - old_count
        else
            old_start = new_start + offset + (new_count == 0 and 1 or 0) - (old_count == 0 and 1 or 0)
            offset = offset + old_count - new_count
        end
        table.insert(out, string.format("@@ -%d,%d +%d,%d @@", old_start, old_count, new_start, new_count))
        vim.list_extend(out, hunk.lines)
    end
    return table.concat(out, "\n") .. "\n"
end

-- How each hunk action finds and applies its zero-context hunks:
--   diff:  extra `git diff` args producing the hunks to act on
--   side:  which side of those hunks lines up with the displayed hunk
--   apply: extra `git apply` args (--cached touches the index, -R reverses)
--   fixed: side build_patch keeps as printed (old for forward, new for -R)
local ACTIONS = {
    -- index -> worktree hunks, applied to the index
    stage = { diff = {}, side = "new", apply = { "--cached" }, fixed = "old", empty = "nothing unstaged in this hunk" },
    -- HEAD -> index hunks, reversed out of the index
    unstage = { diff = { "--cached" }, side = "old", apply = { "--cached", "-R" }, fixed = "new", empty = "nothing staged in this hunk" },
    -- index -> worktree hunks, reversed out of the worktree (like gitsigns reset_hunk)
    reset = { diff = {}, side = "new", apply = { "-R" }, fixed = "new", empty = "nothing unstaged to reset in this hunk" },
}

---Stage (index -> worktree changes), unstage (HEAD -> index changes) or reset
---(discard index -> worktree changes) the parts of a displayed hunk. Staging and
---resetting run in views whose hunks end at the worktree, so they match on the
---new side; unstaging runs in the HEAD and staged views, whose hunks start at
---HEAD, so it matches on the old side.
local function apply_hunk(session, file, hunk, action)
    local spec = ACTIONS[action]
    local view = parse_range(hunk.header)
    if not view then
        return nil, "could not parse hunk header " .. hunk.header
    end
    local root = session.model.root
    local output, err = git_run(root, diff_args(spec.diff, file_paths(file)))
    if not output then
        return nil, err
    end

    local files = parse_diff(output)
    local diff = files[1]
    for _, candidate in ipairs(files) do
        if candidate.path == file.path then
            diff = candidate
        end
    end

    local selected = {}
    for _, candidate in ipairs(diff and diff.hunks or {}) do
        local start, count = spec.side .. "_start", spec.side .. "_count"
        if overlaps(candidate[start], candidate[count], view[start], view[count]) then
            table.insert(selected, candidate)
        end
    end
    if #selected == 0 then
        return nil, spec.empty
    end

    local args = { "apply", "--unidiff-zero", "--whitespace=nowarn" }
    vim.list_extend(args, spec.apply)
    table.insert(args, "-")
    return git_run(root, args, build_patch(diff, selected, spec.fixed))
end

-- Undo -----------------------------------------------------------------------
--
-- Every stage/unstage records the index entries (mode, blob, stage) of the
-- paths it touched, before and after. Undo writes the "before" entries back with
-- `git update-index --index-info`, so it reverts exactly that operation, hunk or
-- whole file, without touching the worktree. Redo writes the "after" entries back.
-- Undo moves a step onto the redo stack and redo moves it back; a new
-- stage/unstage clears the redo stack, like vim's undo. One pair of stacks per
-- repo, shared by all views; resets (D) change the worktree, not the index, so
-- they are not recorded.

local MAX_UNDO = 100
---@alias ZdiffUndoEntry {action: string, what: string, path: string, paths: string[], before: string, after: string}
---@type table<string, ZdiffUndoEntry[]>
local undo_stacks = {}
---@type table<string, ZdiffUndoEntry[]>
local redo_stacks = {}

---`git ls-files --stage -z` records for `paths`, in the format --index-info reads.
local function index_entries(root, paths)
    return git_run(root, vim.list_extend({ "--literal-pathspecs", "ls-files", "--stage", "-z", "--" }, paths))
end

---Replace the index entries of `paths` with `entries` (from index_entries).
local function restore_index(root, paths, entries)
    local format = git_run(root, { "rev-parse", "--show-object-format" })
    local null_oid = string.rep("0", vim.trim(format or "") == "sha256" and 64 or 40)
    -- mode 0 drops every entry for the path, then the saved entries go back in
    local records = {}
    for _, path in ipairs(paths) do
        table.insert(records, "0 " .. null_oid .. "\t" .. path .. "\0")
    end
    return git_run(root, { "update-index", "-z", "--index-info" }, table.concat(records) .. entries)
end

local function push(stacks, root, entry)
    local stack = stacks[root] or {}
    stacks[root] = stack
    table.insert(stack, entry)
    if #stack > MAX_UNDO then
        table.remove(stack, 1)
    end
end

---Record a new stage/unstage; this branches history, so pending redos are dropped.
local function push_undo(root, entry)
    push(undo_stacks, root, entry)
    redo_stacks[root] = nil
end

---Refresh the session, keeping the cursor on the same buffer row and the window
---scrolled the same. zdiff's refresh puts the cursor back on the same source
---line and falls back to the file header when that line is gone (e.g. the hunk
---just left the unstaged view); this lets whatever followed slide up instead.
local function refresh_in_place(session)
    local view = vim.fn.winsaveview()
    session:refresh()
    if session:is_current() then
        view.lnum = math.min(view.lnum, vim.api.nvim_buf_line_count(session.buf))
        view.topline = math.min(view.topline, view.lnum)
        vim.fn.winrestview(view)
    end
end

---@param action "stage"|"unstage"|"reset"
local function hunk_action(action)
    local session = session_for(vim.api.nvim_get_current_buf())
    if not session or not session.rendered then
        return
    end
    local base = session.model.base
    if action == "unstage" and base ~= "" and base ~= STAGED then
        warn("unstaging only works in the HEAD and staged views; switch views to unstage")
        return
    end
    if action == "reset" and base == STAGED then
        -- staged hunks end at the index; there is no worktree change here to discard
        warn("reset discards unstaged changes; switch to the HEAD or unstaged view to reset")
        return
    end
    local file, hunk, err = hunk_at_cursor(session)
    if not file then
        warn(err)
        return
    end
    if action == "stage" and hunk and base == STAGED then
        -- staged hunks end at the index, not the worktree; `a` on the file header still stages the rest of the file
        warn("this hunk is already staged")
        return
    end

    local root = session.model.root
    local paths = file_paths(file)
    local before = action ~= "reset" and index_entries(root, paths) or nil
    local ok
    if file.status == "?" then
        if action == "unstage" then
            warn("untracked file has nothing staged")
            return
        elseif action == "reset" then
            warn("untracked file has no index version to reset to; delete it manually")
            return
        end
        ok, err = git_run(root, { "add", "--", file.path })
    elseif not hunk then
        -- cursor on the file header: whole file
        if action == "stage" then
            ok, err = git_run(root, vim.list_extend({ "add", "-A", "--" }, file_paths(file)))
        elseif action == "unstage" then
            ok, err = git_run(root, vim.list_extend({ "reset", "-q", "--" }, file_paths(file)))
        else
            if vim.fn.confirm("Discard all unstaged changes to " .. file.path .. "?", "&Yes\n&No", 2) ~= 1 then
                return
            end
            -- restore the worktree copy from the index (old_path of a rename is not in the worktree)
            ok, err = git_run(root, { "checkout", "-q", "--", file.path })
        end
    else
        if action == "reset" and vim.fn.confirm("Discard unstaged changes in this hunk of " .. file.path .. "?", "&Yes\n&No", 2) ~= 1 then
            return
        end
        ok, err = apply_hunk(session, file, hunk, action)
    end

    if not ok then
        warn(err or "git failed")
        return
    end
    if action == "reset" then
        -- the worktree file changed on disk; reload any buffer showing it
        local buf = vim.fn.bufnr(root .. "/" .. file.path)
        if buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
            vim.cmd.checktime(tostring(buf))
        end
    end
    if before then
        local after = index_entries(root, paths)
        if after and after ~= before then
            push_undo(root, {
                action = action,
                what = (hunk and file.status ~= "?") and "hunk" or "file",
                path = file.path,
                paths = paths,
                before = before,
                after = after,
            })
        end
    end
    refresh_in_place(session)
end

---Pop the top step off one stack, write its index state back, and push it onto
---the other. Asks first if the files' index entries are no longer what the step
---left them as (e.g. staged outside zdiff).
---@param redo boolean
local function step_history(redo)
    local session = session_for(vim.api.nvim_get_current_buf())
    if not session or not session.rendered then
        return
    end
    local root = session.model.root
    local name = redo and "redo" or "undo"
    local from = redo and redo_stacks or undo_stacks
    local to = redo and undo_stacks or redo_stacks
    local stack = from[root] or {}
    local entry = stack[#stack]
    if not entry then
        vim.notify("[zdiff] nothing to " .. name)
        return
    end
    -- undo goes after -> before, redo goes before -> after
    local expected = redo and entry.before or entry.after
    local wanted = redo and entry.after or entry.before

    local current, err = index_entries(root, entry.paths)
    if not current then
        warn("could not read the index: " .. (err or "unknown error"))
        return
    end
    if current ~= expected then
        local choice = vim.fn.confirm(entry.path .. " changed in the index since then. " .. (redo and "Redo" or "Undo") .. " anyway?", "&Yes\n&No\n&Drop this " .. name .. " step", 2)
        if choice == 3 then
            table.remove(stack)
            vim.notify("[zdiff] dropped " .. name .. " step for " .. entry.path)
            return
        elseif choice ~= 1 then
            return
        end
    end

    local ok
    ok, err = restore_index(root, entry.paths, wanted)
    if not ok then
        warn(name .. " failed: " .. (err or "git failed"))
        return
    end
    table.remove(stack)
    push(to, root, entry)
    refresh_in_place(session)
    local verb = entry.action == "stage" and "staging" or "unstaging"
    local target = entry.what == "hunk" and ("hunk in " .. entry.path) or entry.path
    vim.notify(string.format("[zdiff] %s %s %s (%d more to %s)", redo and "redid" or "undid", verb, target, #stack, name))
end

---Undo the most recent stage/unstage in this repo (repeat to keep going back).
function M.undo()
    step_history(false)
end

---Redo the most recently undone stage/unstage (repeat to keep going forward).
function M.redo()
    step_history(true)
end

---Whether the hunk (or, with no hunk, the file) under the cursor still has
---unstaged changes, i.e. whether toggling should stage rather than unstage.
local function has_unstaged(session, file, hunk)
    local model = session.model
    if model.base == UNSTAGED then
        return true
    elseif model.base == STAGED then
        return false
    elseif model.base ~= "" then
        return true -- branch views can only stage
    elseif file.status == "?" then
        return true
    end

    if not hunk then
        local output = git_run(model.root, vim.list_extend({ "diff", "--name-only", "--" }, file_paths(file)))
        return output == nil or output ~= ""
    end

    -- same per-line labels the HEAD view's signs use
    local labels = stage_labels(model)
    if not labels then
        return true
    end
    local added = labels.added[file.path] or {}
    local deleted = labels.deleted[file.path] or {}
    for _, line in ipairs(hunk.lines) do
        if (line.kind == "add" and added[line.new_line]) or (line.kind == "delete" and not deleted[line.old_line]) then
            return true
        end
    end
    return false
end

---Stage the hunk under the cursor if any of it is unstaged, otherwise unstage
---it (the whole file on its header line). A partially staged hunk gets the rest
---staged first; toggling again unstages all of it.
function M.toggle_stage()
    local session = session_for(vim.api.nvim_get_current_buf())
    if not session or not session.rendered then
        return
    end
    local file, hunk = hunk_at_cursor(session)
    if not file then
        hunk_action("stage") -- reports what is wrong under the cursor
        return
    end
    hunk_action(has_unstaged(session, file, hunk) and "stage" or "unstage")
end

---Stage the hunk under the cursor (the whole file on its header line).
function M.stage_hunk()
    hunk_action("stage")
end

---Unstage the hunk under the cursor (the whole file on its header line). HEAD and staged views only.
function M.unstage_hunk()
    hunk_action("unstage")
end

---Discard the unstaged changes in the hunk under the cursor, like gitsigns
---reset_hunk (the whole file on its header line). Always asks for confirmation.
---Not in the staged view.
function M.reset_hunk()
    hunk_action("reset")
end

return M
