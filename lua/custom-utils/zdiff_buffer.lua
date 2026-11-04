-- Wrapper around zdiff.nvim (post-rewrite main branch) that adds:
--   * one key to open and close the diff
--   * every file expanded on open
--   * landing on the line you were editing
--   * an "unstaged" mode that diffs the worktree against the index
--
-- zdiff has no public extension API, so this leans on: zdiff._sessions,
-- zdiff.git.changes/patch, zdiff.render.render, zdiff.model.toggle_file and the
-- session's model/rendered fields and render/cursor methods.

local M = {}

-- ':' is not allowed in git ref names, so this base can never shadow a real ref.
local UNSTAGED = ":unstaged"
-- zdiff loads a file's patch with `git diff --unified=3 <target> -- <path>`. With
-- no commit on that command line git compares the worktree against the index, so
-- an option with no visible effect stands in for the target in unstaged mode.
local INDEX_TARGET = "--no-ext-diff"
local DEFAULT_BRANCH = "main"

local function git_run(root, args)
    local argv = { "git", "-C", root }
    vim.list_extend(argv, args)
    local result = vim.system(argv, { text = false }):wait()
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

---Same shape as zdiff.git.changes(), but for worktree-vs-index changes.
local function unstaged_changes(root)
    local stats_out, status_out, untracked_out, err
    stats_out, err = git_run(root, { "diff", "--numstat", "-z" })
    if not stats_out then
        return nil, err
    end
    status_out, err = git_run(root, { "diff", "--name-status", "-z" })
    if not status_out then
        return nil, err
    end
    untracked_out, err = git_run(root, { "ls-files", "--others", "--exclude-standard", "-z" })
    if not untracked_out then
        return nil, err
    end

    local stats = {}
    local parts = split_nul(stats_out)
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

    local files = {}
    parts = split_nul(status_out)
    i = 1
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
    return { root = root, base = UNSTAGED, target = INDEX_TARGET, files = files }
end

local patched = false

local function patch_zdiff()
    if patched then
        return
    end
    patched = true

    -- also covers ZdiffRefresh, which reloads through git.changes(root, base)
    local git = require("zdiff.git")
    local changes = git.changes
    git.changes = function(root, base)
        if base == UNSTAGED then
            return unstaged_changes(root)
        end
        return changes(root, base)
    end

    local renderer = require("zdiff.render")
    local render = renderer.render
    renderer.render = function(model)
        local rendered = render(model)
        if model.base == UNSTAGED then
            rendered.lines[1] = "Unstaged changes"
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

---Expand every collapsed file in the session, which must be the current buffer.
local function expand_all(session)
    local model = require("zdiff.model")
    local git = require("zdiff.git")
    local state = session.model
    local load_patch = function(file)
        return git.patch(state.root, state.target, file)
    end

    local changed, failed = false, {}
    for idx, file in ipairs(state.files) do
        if not file.expanded then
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
        vim.notify("[zdiff] could not expand:\n" .. table.concat(failed, "\n"), vim.log.levels.WARN)
    end
end

---Put the cursor on the diff line closest to `lnum` of `path`, falling back to
---the file's header line.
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

---@param base? string zdiff base: nil/"" for uncommitted, a ref, or UNSTAGED
local function open(base)
    patch_zdiff()
    local win = vim.api.nvim_get_current_win()
    local buf = vim.api.nvim_get_current_buf()
    local path, lnum = source_position()

    require("zdiff").open(base)
    local session = session_for(vim.api.nvim_get_current_buf())
    if not session then
        return -- not a repo / bad ref; zdiff already reported it
    end
    if vim.bo[buf].filetype ~= "zdiff" then
        previous[win] = buf
    end

    expand_all(session)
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

---Open zdiff, or close it if it is already showing in this tab.
---@param base_ref? string git ref to diff against. nil compares against HEAD.
---@param opts? {unstaged?: boolean} compare the worktree against the index instead
function M.toggle(base_ref, opts)
    local win = find_zdiff_win()
    if win then
        close(win)
        return
    end
    open((opts or {}).unstaged and UNSTAGED or base_ref)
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

---Switch between uncommitted changes and the default branch.
function M.toggle_mode()
    local base = (vim.b.zdiff or {}).base or ""
    if base == "" or base == UNSTAGED then
        open(DEFAULT_BRANCH)
    else
        open()
    end
end

return M
