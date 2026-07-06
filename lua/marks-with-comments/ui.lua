local db = require("marks-with-comments.db")
local config = require("marks-with-comments.config")
local git = require("marks-with-comments.git")
local signs = require("marks-with-comments.signs")

local M = {}

local function notify(message, level)
    vim.notify(message, level or vim.log.levels.INFO, { title = "marks-with-comments" })
end

local function line_text(line)
    return vim.api.nvim_buf_get_lines(0, line - 1, line, false)[1] or ""
end

local function cursor_mark(comment)
    local ctx = git.context()
    local cursor = vim.api.nvim_win_get_cursor(0)

    return {
        repo_root = ctx.repo_root,
        branch = ctx.branch,
        file_path = ctx.file_path,
        line = cursor[1],
        col = cursor[2],
        comment = comment,
        line_text = line_text(cursor[1]),
    }
end

local function prompt_comment(prompt, default, callback)
    vim.ui.input({ prompt = prompt, default = default }, function(input)
        if input == nil then
            return
        end

        input = vim.trim(input)

        if input == "" then
            notify("Mark comment cannot be empty", vim.log.levels.WARN)
            return
        end

        callback(input)
    end)
end

--- Prompt for a comment and create a mark on the current line.
---@return nil
function M.create_mark()
    prompt_comment("Mark comment: ", "", function(comment)
        db.upsert(cursor_mark(comment))
        signs.refresh_current_buffer()
        notify("Mark saved")
    end)
end

--- Prompt for a replacement comment for the mark on the current line.
---@return nil
function M.edit_mark()
    local ctx = git.context()
    local line = vim.api.nvim_win_get_cursor(0)[1]
    local existing = db.get_at(ctx, line)

    if existing == nil then
        notify("No mark on this line", vim.log.levels.WARN)
        return
    end

    prompt_comment("Edit mark: ", existing.comment, function(comment)
        db.upsert(cursor_mark(comment))
        signs.refresh_current_buffer()
        notify("Mark updated")
    end)
end

--- Delete the mark on the current line.
---@return nil
function M.delete_mark()
    local ctx = git.context()
    local line = vim.api.nvim_win_get_cursor(0)[1]

    if db.delete_at(ctx, line) then
        signs.refresh_current_buffer()
        notify("Mark deleted")
    else
        notify("No mark on this line", vim.log.levels.WARN)
    end
end

--- Create a mark on the current line, or confirm deletion when one exists.
---@return nil
function M.toggle_mark()
    local ctx = git.context()
    local line = vim.api.nvim_win_get_cursor(0)[1]
    local existing = db.get_at(ctx, line)

    if existing == nil then
        M.create_mark()
        return
    end

    vim.ui.select({ "Delete", "Cancel" }, { prompt = "Delete this mark?" }, function(choice)
        if choice == "Delete" and db.delete_at(ctx, line) then
            signs.refresh_current_buffer()
            notify("Mark deleted")
        end
    end)
end

local function strip_ansi(value)
    return value:gsub("\27%[[0-9;]*m", "")
end

--- Remove ANSI escape sequences from picker text.
---@param value string
---@return string text text without ANSI escape sequences
function M.strip_ansi(value)
    return strip_ansi(value)
end

local function entry(mark)
    local comment = mark.comment:gsub("\n", " ")
    local location = string.format("%s:%d:%d", mark.file_path, mark.line, mark.col + 1)
    local highlights = config.options.picker.highlights

    return string.format("%s  %s", M.ansi_from_hl(highlights.location, location), M.ansi_from_hl(highlights.note, comment))
end

--- Apply a highlight group's foreground color to text as an ANSI escape code.
---@param hl string? highlight group name
---@param text string text to colorize
---@return string text ANSI-colored text, or original text when no foreground exists
function M.ansi_from_hl(hl, text)
    if not hl or vim.fn.hlexists(hl) ~= 1 then
        return text
    end

    local highlight = vim.api.nvim_get_hl(0, { name = hl, link = false })

    if not highlight.fg then
        return text
    end

    local red = math.floor(highlight.fg / 65536) % 256
    local green = math.floor(highlight.fg / 256) % 256
    local blue = highlight.fg % 256

    return string.format("\27[38;2;%d;%d;%dm%s\27[0m", red, green, blue, text)
end

--- Convert marks into fzf display entries.
---@param marks marks-with-comments.Mark[]
---@return string[] entries formatted picker entries
function M.entries(marks)
    return vim.tbl_map(entry, marks)
end

--- Convert a mark into an fzf-lua preview target.
---@param mark marks-with-comments.Mark
---@param ctx marks-with-comments.Context
---@return table preview fzf-lua preview entry
function M.preview_entry(mark, ctx)
    return {
        path = vim.fs.joinpath(ctx.repo_root, mark.file_path),
        line = mark.line,
        col = mark.col + 1,
    }
end

local function previewer(entries, marks, ctx)
    return {
        _ctor = function()
            local preview = require("fzf-lua.previewer.builtin").buffer_or_file:extend()

            function preview:parse_entry(entry_str)
                local index = M.entry_index(entries, entry_str)
                local mark = marks[index]

                if mark == nil then
                    return nil
                end

                return M.preview_entry(mark, ctx)
            end

            return preview
        end,
    }
end

--- Find the source mark index for a selected fzf entry.
---@param entries string[] picker entries
---@param selected_entry string selected picker entry
---@return integer? index matching 1-based entry index
function M.entry_index(entries, selected_entry)
    local selected = strip_ansi(selected_entry)

    for index, item in ipairs(entries) do
        if strip_ansi(item) == selected then
            return index
        end
    end

    return nil
end

--- List marks in the current branch with fzf-lua.
---@return nil
function M.list_marks()
    local ctx = git.context()
    local marks = db.list(ctx)

    if #marks == 0 then
        notify("No marks in current branch")
        return
    end

    local fzf = require("fzf-lua")
    local entries = M.entries(marks)

    fzf.fzf_exec(entries, {
        prompt = string.format("Marks [%s]> ", ctx.branch),
        previewer = previewer(entries, marks, ctx),
        fzf_opts = {
            ["--ansi"] = true,
        },
        actions = {
            ["default"] = function(selected)
                local selected_entry = selected and selected[1]

                if selected_entry == nil then
                    return
                end

                local index = M.entry_index(entries, selected_entry)
                local mark = marks[index]

                if mark == nil then
                    return
                end

                vim.cmd.edit(vim.fn.fnameescape(vim.fs.joinpath(ctx.repo_root, mark.file_path)))
                vim.api.nvim_win_set_cursor(0, { mark.line, mark.col })
                signs.refresh_current_buffer()
            end,
        },
    })
end

return M
