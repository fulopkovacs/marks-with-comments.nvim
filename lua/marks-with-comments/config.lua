local M = {}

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

M.options = vim.deepcopy(defaults)

local function default_sign_text()
    local has_devicons = pcall(require, "nvim-web-devicons")

    if has_devicons then
        return "󰛓"
    end

    return "📝"
end

function M.setup(opts)
    M.options = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})

    if M.options.signs.text == nil then
        M.options.signs.text = default_sign_text()
    end

    return M.options
end

function M.default_sign_text()
    return default_sign_text()
end

return M
