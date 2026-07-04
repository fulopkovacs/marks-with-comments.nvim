local db = require("marks-with-comments.db")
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

function M.create_mark()
    prompt_comment("Mark comment: ", "", function(comment)
        db.upsert(cursor_mark(comment))
        signs.refresh_current_buffer()
        notify("Mark saved")
    end)
end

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

local function entry(mark)
    local comment = mark.comment:gsub("\n", " ")
    return string.format("%s:%d:%d: %s", mark.file_path, mark.line, mark.col + 1, comment)
end

function M.entries(marks)
    return vim.tbl_map(entry, marks)
end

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
        actions = {
            ["default"] = function(selected)
                local selected_entry = selected and selected[1]

                if selected_entry == nil then
                    return
                end

                local index = vim.fn.index(entries, selected_entry) + 1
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
