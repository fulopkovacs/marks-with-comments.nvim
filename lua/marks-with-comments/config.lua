local M = {}

---@class marks-with-comments.SignsConfig
---@field enabled? boolean whether signs are displayed in buffers
---@field text? string sign text; defaults to a note icon, using nvim-web-devicons when available
---@field texthl? string highlight group used for sign text
---@field priority? integer extmark sign priority

---@class marks-with-comments.PickerHighlightsConfig
---@field location? string highlight group used for file locations in the fzf picker
---@field note? string highlight group used for comments in the fzf picker

---@class marks-with-comments.PickerConfig
---@field highlights? marks-with-comments.PickerHighlightsConfig

---@class marks-with-comments.KeymapsConfig
---@field toggle? string|false normal-mode mapping for toggling a mark
---@field delete? string|false normal-mode mapping for deleting a mark
---@field edit? string|false normal-mode mapping for editing a mark
---@field create? string|false normal-mode mapping for creating a mark
---@field list? string|false normal-mode mapping for listing branch marks

---@class marks-with-comments.Config
---@field db_path? string sqlite database path
---@field signs? marks-with-comments.SignsConfig sign display options
---@field picker? marks-with-comments.PickerConfig fzf picker display options
---@field keymaps? marks-with-comments.KeymapsConfig normal-mode mappings

local defaults = {
    db_path = vim.fs.joinpath(vim.fn.stdpath("data"), "marks-with-comments", "marks.sqlite3"),
    signs = {
        enabled = true,
        text = nil,
        texthl = "MarksWithCommentsSign",
        priority = 10,
    },
    picker = {
        highlights = {
            location = "Comment",
            note = "String",
        },
    },
    keymaps = {
        toggle = "mt",
        delete = "md",
        edit = "me",
        create = "mc",
        list = "ml",
    },
}

---@type marks-with-comments.Config
M.options = vim.deepcopy(defaults)

local function default_sign_text()
    local has_devicons = pcall(require, "nvim-web-devicons")

    if has_devicons then
        return "󰛓"
    end

    return "📝"
end

--- Configure storage, signs, picker highlighting, and default keymaps.
---
--- The default database path is:
---
--- ```text
--- stdpath("data")/marks-with-comments/marks.sqlite3
--- ```
---
--- Marks are scoped by git repository root, git branch, relative file path, and
--- line number. In detached HEAD, the branch is stored as `detached:<short-sha>`.
--- Outside a git repository, marks are grouped under the current working
--- directory and branch `NO_BRANCH`.
---
--- Default options:
---
--- ```lua
--- require("marks-with-comments").setup({
---     db_path = vim.fs.joinpath(vim.fn.stdpath("data"), "marks-with-comments", "marks.sqlite3"),
---     signs = {
---         enabled = true,
---         text = nil,
---         texthl = "MarksWithCommentsSign",
---         priority = 10,
---     },
---     picker = {
---         highlights = {
---             location = "Comment",
---             note = "String",
---         },
---     },
---     keymaps = {
---         toggle = "mt",
---         delete = "md",
---         edit = "me",
---         create = "mc",
---         list = "ml",
---     },
--- })
--- ```
---@param opts? marks-with-comments.Config
---@return marks-with-comments.Config options merged options
function M.setup(opts)
    M.options = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})

    if M.options.signs.text == nil then
        M.options.signs.text = default_sign_text()
    end

    return M.options
end

--- Return the sign text selected when `signs.text` is omitted.
---
--- Uses a devicons note glyph when `nvim-web-devicons` is available and falls
--- back to a plain note emoji otherwise.
---@return string text default sign text
function M.default_sign_text()
    return default_sign_text()
end

return M
