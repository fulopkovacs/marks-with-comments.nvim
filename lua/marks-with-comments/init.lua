local config = require("marks-with-comments.config")
local signs = require("marks-with-comments.signs")
local ui = require("marks-with-comments.ui")

local M = {}

---@brief
--- Add short comments to marked lines, store them globally in sqlite, scope them
--- by git branch, and browse them with fzf-lua.
---
--- The plugin exposes a small UI around `vim.ui.input`, `vim.ui.select`, and
--- fzf-lua. Marks are keyed by repository root, branch, relative file path, and
--- line number.
---
--- User commands mirror the Lua API: `:MarksWithCommentsCreate`,
--- `:MarksWithCommentsEdit`, `:MarksWithCommentsDelete`,
--- `:MarksWithCommentsToggle`, and `:MarksWithCommentsList`.

local function map(lhs, rhs, desc)
    if lhs == false or lhs == nil or lhs == "" then
        return
    end

    vim.keymap.set("n", lhs, rhs, { desc = desc, silent = true })
end

--- Configure marks-with-comments.nvim.
---
--- Calling setup installs the configured normal-mode keymaps and initializes the
--- sign refresher. Set any keymap to `false`, `nil`, or an empty string to skip
--- that mapping.
---@param opts? marks-with-comments.Config
---@return nil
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

--- Create a mark with a comment on the current line.
---
--- Prompts for the comment with `vim.ui.input`, saves it to sqlite, refreshes
--- signs in the current buffer, and notifies when the mark is saved.
---@return nil
function M.create_mark()
    ui.create_mark()
end

--- Edit the mark comment on the current line.
---
--- If the current line has no mark, this shows a warning and leaves storage
--- unchanged.
---@return nil
function M.edit_mark()
    ui.edit_mark()
end

--- Delete the mark on the current line.
---
--- If the current line has no mark, this shows a warning and leaves storage
--- unchanged.
---@return nil
function M.delete_mark()
    ui.delete_mark()
end

--- Toggle a mark on the current line.
---
--- Creates a mark when the current line is unmarked. When a mark already exists,
--- asks for confirmation before deleting it.
---@return nil
function M.toggle_mark()
    ui.toggle_mark()
end

--- List marks for the current git branch with fzf-lua.
---
--- Selecting an entry opens the marked file, jumps to the saved line and column,
--- and refreshes signs in the destination buffer.
---@return nil
function M.list_marks()
    ui.list_marks()
end

return M
