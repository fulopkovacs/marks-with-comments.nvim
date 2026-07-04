local config = require("marks-with-comments.config")

local M = {}

local db

local function ensure_dir(path)
    vim.fn.mkdir(vim.fs.dirname(path), "p")
end

local function database()
    if db ~= nil then
        return db
    end

    local sqlite = require("sqlite")
    local path = config.options.db_path
    ensure_dir(path)

    db = sqlite.new(path, { keep_open = true })
    db:eval([[
        CREATE TABLE IF NOT EXISTS marks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            repo_root TEXT NOT NULL,
            branch TEXT NOT NULL,
            file_path TEXT NOT NULL,
            line INTEGER NOT NULL,
            col INTEGER NOT NULL,
            comment TEXT NOT NULL,
            line_text TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            UNIQUE(repo_root, branch, file_path, line)
        )
    ]])
    db:eval([[CREATE INDEX IF NOT EXISTS marks_branch_idx ON marks(repo_root, branch)]])

    return db
end

local function now()
    return os.time()
end

local function rows(result)
    if type(result) ~= "table" then
        return {}
    end

    return result
end

function M.reset()
    if db ~= nil then
        pcall(function()
            db:close()
        end)
    end

    db = nil
end

function M.upsert(mark)
    local timestamp = now()

    database():eval(
        [[
            INSERT INTO marks (repo_root, branch, file_path, line, col, comment, line_text, created_at, updated_at)
            VALUES (:repo_root, :branch, :file_path, :line, :col, :comment, :line_text, :created_at, :updated_at)
            ON CONFLICT(repo_root, branch, file_path, line)
            DO UPDATE SET
                col = excluded.col,
                comment = excluded.comment,
                line_text = excluded.line_text,
                updated_at = excluded.updated_at
        ]],
        {
            repo_root = mark.repo_root,
            branch = mark.branch,
            file_path = mark.file_path,
            line = mark.line,
            col = mark.col,
            comment = mark.comment,
            line_text = mark.line_text,
            created_at = timestamp,
            updated_at = timestamp,
        }
    )
end

function M.get_at(ctx, line)
    local result = rows(database():eval(
        [[
            SELECT * FROM marks
            WHERE repo_root = :repo_root AND branch = :branch AND file_path = :file_path AND line = :line
            LIMIT 1
        ]],
        {
            repo_root = ctx.repo_root,
            branch = ctx.branch,
            file_path = ctx.file_path,
            line = line,
        }
    ))

    return result[1]
end

function M.delete_at(ctx, line)
    local existing = M.get_at(ctx, line)

    if existing == nil then
        return false
    end

    database():eval(
        [[
            DELETE FROM marks
            WHERE repo_root = :repo_root AND branch = :branch AND file_path = :file_path AND line = :line
        ]],
        {
            repo_root = ctx.repo_root,
            branch = ctx.branch,
            file_path = ctx.file_path,
            line = line,
        }
    )

    return true
end

function M.list(ctx)
    return rows(database():eval(
        [[
            SELECT * FROM marks
            WHERE repo_root = :repo_root AND branch = :branch
            ORDER BY file_path ASC, line ASC
        ]],
        {
            repo_root = ctx.repo_root,
            branch = ctx.branch,
        }
    ))
end

function M.list_for_file(ctx)
    return rows(database():eval(
        [[
            SELECT * FROM marks
            WHERE repo_root = :repo_root AND branch = :branch AND file_path = :file_path
            ORDER BY line ASC
        ]],
        {
            repo_root = ctx.repo_root,
            branch = ctx.branch,
            file_path = ctx.file_path,
        }
    ))
end

return M
