local function slug(s)
    s = s:lower():gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
    return s ~= "" and s or "section"
end

local function convert(lines)
    local out, stack, in_fence, skip_blank = {}, {}, false, false
    local function trim_trailing()
        while out[#out] == "" do
            table.remove(out)
        end
    end
    local function close_to(level)
        while #stack > 0 and stack[#stack].level >= level do
            trim_trailing()
            table.insert(out, "</" .. table.remove(stack).tag .. ">")
        end
    end
    for _, line in ipairs(lines) do
        if line:match("^%s*```") or line:match("^%s*~~~") then
            in_fence = not in_fence
        end
        local hashes, title
        if not in_fence then
            hashes, title = line:match("^(#+)%s+(.-)%s*#*%s*$")
        end
        if hashes then
            close_to(#hashes)
            local tag = slug(title)
            table.insert(out, "<" .. tag .. ">")
            table.insert(stack, { level = #hashes, tag = tag })
            skip_blank = true
        elseif not (skip_blank and line == "") then
            skip_blank = false
            table.insert(out, line)
        end
    end
    close_to(1)
    return out
end

vim.api.nvim_create_user_command("MdToXml", function(o)
    local lines = vim.api.nvim_buf_get_lines(0, o.line1 - 1, o.line2, false)
    local xml = convert(lines)
    if o.bang then
        vim.fn.setreg("+", table.concat(xml, "\n"))
        vim.notify("XML copied to clipboard")
    else
        vim.api.nvim_buf_set_lines(0, o.line1 - 1, o.line2, false, xml)
    end
end, { range = "%", bang = true, desc = "Markdown headings to XML tags (! = yank)" })
