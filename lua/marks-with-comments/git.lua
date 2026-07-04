local M = {}

local function git(args, cwd)
    local Job = require("plenary.job")
    local stdout, code = Job:new({
        command = "git",
        args = args,
        cwd = cwd,
    }):sync()

    if code ~= 0 then
        return nil
    end

    return vim.trim(table.concat(stdout or {}, "\n"))
end

function M.repo_root(path)
    local cwd = path or vim.fn.getcwd()
    local root = git({ "rev-parse", "--show-toplevel" }, cwd)

    if root == nil or root == "" then
        return vim.fn.getcwd()
    end

    return vim.fs.normalize(root)
end

function M.branch(root)
    local branch = git({ "branch", "--show-current" }, root)

    if branch == nil or branch == "" then
        local head = git({ "rev-parse", "--short", "HEAD" }, root)

        if head ~= nil and head ~= "" then
            return "detached:" .. head
        end

        return "NO_BRANCH"
    end

    return branch
end

function M.relative_path(file_path, root)
    local normalized_file = vim.fs.normalize(file_path)
    local normalized_root = vim.fs.normalize(root)
    local relative = vim.fs.relpath(normalized_root, normalized_file)

    return relative or normalized_file
end

function M.context(bufnr)
    bufnr = bufnr or 0
    local file_path = vim.api.nvim_buf_get_name(bufnr)

    if file_path == "" then
        file_path = vim.fn.getcwd()
    end

    local root = M.repo_root(vim.fs.dirname(file_path))

    return {
        repo_root = root,
        branch = M.branch(root),
        file_path = M.relative_path(file_path, root),
        absolute_path = file_path,
    }
end

return M
