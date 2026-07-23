local config = require("marks-with-comments.config")
local db = require("marks-with-comments.db")
local git = require("marks-with-comments.git")

local M = {}

local namespace = vim.api.nvim_create_namespace("marks-with-comments")

--- Return the namespace used for mark signs.
---@return integer namespace extmark namespace id
function M.namespace()
    return namespace
end

--- Refresh mark signs in a buffer.
---
--- Signs are cleared first, then recreated for marks saved for the buffer's git
--- context. Unnamed buffers and buffers outside a usable context are ignored.
---@param bufnr? integer buffer handle, defaults to current buffer
---@return nil
function M.refresh_buffer(bufnr)
    bufnr = bufnr or vim.api.nvim_get_current_buf()

    if not vim.api.nvim_buf_is_valid(bufnr) then
        return
    end

    if not config.options.signs.enabled then
        vim.api.nvim_buf_clear_namespace(bufnr, namespace, 0, -1)
        return
    end

    if vim.api.nvim_buf_get_name(bufnr) == "" then
        return
    end

    vim.api.nvim_buf_clear_namespace(bufnr, namespace, 0, -1)

    local ok, ctx = pcall(git.context, bufnr)

    if not ok then
        return
    end

    local line_count = vim.api.nvim_buf_line_count(bufnr)

    for _, mark in ipairs(db.list_for_file(ctx)) do
        if mark.line <= line_count then
            vim.api.nvim_buf_set_extmark(bufnr, namespace, mark.line - 1, 0, {
                sign_text = config.options.signs.text,
                sign_hl_group = config.options.signs.texthl,
                priority = config.options.signs.priority,
            })
        end
    end
end

--- Refresh mark signs in the current buffer.
---@return nil
function M.refresh_current_buffer()
    M.refresh_buffer(0)
end

--- Define the sign highlight and install autocmds that keep signs current.
---@return nil
function M.setup()
    vim.api.nvim_set_hl(0, config.options.signs.texthl, { default = true, link = "DiagnosticInfo" })

    local group = vim.api.nvim_create_augroup("MarksWithCommentsSigns", { clear = true })

    vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "FocusGained" }, {
        group = group,
        callback = function(args)
            M.refresh_buffer(args.buf)
        end,
    })

    M.refresh_current_buffer()
end

return M
