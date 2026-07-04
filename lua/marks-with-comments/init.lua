local config = require("marks-with-comments.config")
local signs = require("marks-with-comments.signs")
local ui = require("marks-with-comments.ui")

local M = {}

local function map(lhs, rhs, desc)
    if lhs == false or lhs == nil or lhs == "" then
        return
    end

    vim.keymap.set("n", lhs, rhs, { desc = desc, silent = true })
end

function M.setup(opts)
    local options = config.setup(opts)
    local keymaps = options.keymaps or {}

    map(keymaps.toggle, M.toggle_mark, "Toggle mark with comment")
    map(keymaps.delete, M.delete_mark, "Delete mark with comment")
    map(keymaps.edit, M.edit_mark, "Edit mark with comment")
    map(keymaps.create, M.create_mark, "Create mark with comment")
    map(keymaps.list, M.list_marks, "List branch marks with comments")

    signs.setup()
end

function M.create_mark()
    ui.create_mark()
end

function M.edit_mark()
    ui.edit_mark()
end

function M.delete_mark()
    ui.delete_mark()
end

function M.toggle_mark()
    ui.toggle_mark()
end

function M.list_marks()
    ui.list_marks()
end

return M
