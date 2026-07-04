local config = require("marks-with-comments.config")
local db = require("marks-with-comments.db")
local git = require("marks-with-comments.git")
local signs = require("marks-with-comments.signs")
local ui = require("marks-with-comments.ui")

describe("marks-with-comments", function()
    local temp_dir

    local function path(...)
        return vim.fs.joinpath(temp_dir, ...)
    end

    before_each(function()
        temp_dir = vim.fn.tempname()
        vim.fn.mkdir(temp_dir, "p")
        config.setup({ db_path = path("marks.sqlite3") })
        db.reset()
    end)

    after_each(function()
        db.reset()
        vim.fn.delete(temp_dir, "rf")
    end)

    it("merges config with defaults", function()
        local options = config.setup({ keymaps = { create = "<leader>mc" } })

        assert.are.equal("<leader>mc", options.keymaps.create)
        assert.are.equal("mt", options.keymaps.toggle)
        assert.is_true(options.signs.enabled)
    end)

    it("allows configuring the sign text", function()
        local options = config.setup({ signs = { text = "N" } })

        assert.are.equal("N", options.signs.text)
    end)

    it("allows configuring picker highlights", function()
        local options = config.setup({ picker = { highlights = { note = "Identifier" } } })

        assert.are.equal("Comment", options.picker.highlights.location)
        assert.are.equal("Identifier", options.picker.highlights.note)
    end)

    it("creates, reads, updates, deletes, and filters marks by branch", function()
        local ctx = {
            repo_root = path("repo"),
            branch = "main",
            file_path = "lua/example.lua",
        }

        db.upsert({
            repo_root = ctx.repo_root,
            branch = ctx.branch,
            file_path = ctx.file_path,
            line = 10,
            col = 4,
            comment = "first note",
            line_text = "local x = 1",
        })

        assert.are.equal("first note", db.get_at(ctx, 10).comment)

        db.upsert({
            repo_root = ctx.repo_root,
            branch = ctx.branch,
            file_path = ctx.file_path,
            line = 10,
            col = 5,
            comment = "updated note",
            line_text = "local x = 2",
        })

        assert.are.equal("updated note", db.get_at(ctx, 10).comment)
        assert.are.equal(1, #db.list(ctx))
        assert.are.equal(1, #db.list_for_file(ctx))

        db.upsert({
            repo_root = ctx.repo_root,
            branch = ctx.branch,
            file_path = "lua/other.lua",
            line = 10,
            col = 4,
            comment = "other note",
            line_text = "local y = 1",
        })

        assert.are.equal(2, #db.list(ctx))
        assert.are.equal(1, #db.list_for_file(ctx))

        db.upsert({
            repo_root = ctx.repo_root,
            branch = "feature",
            file_path = ctx.file_path,
            line = 10,
            col = 4,
            comment = "feature note",
            line_text = "local x = 1",
        })

        assert.are.equal(2, #db.list(ctx))
        assert.is_true(db.delete_at(ctx, 10))
        assert.is_nil(db.get_at(ctx, 10))
    end)

    it("places signs for marks in the current buffer", function()
        local repo = path("repo")
        local file_path = vim.fs.joinpath(repo, "lua", "example.lua")

        vim.fn.mkdir(vim.fs.joinpath(repo, ".git"), "p")
        vim.fn.mkdir(vim.fs.dirname(file_path), "p")
        vim.fn.writefile({ "one", "two" }, file_path)
        vim.cmd.edit(vim.fn.fnameescape(file_path))

        config.setup({
            db_path = path("marks.sqlite3"),
            signs = {
                text = "N",
            },
        })

        local ctx = git.context()

        db.upsert({
            repo_root = ctx.repo_root,
            branch = ctx.branch,
            file_path = ctx.file_path,
            line = 2,
            col = 0,
            comment = "signed note",
            line_text = "two",
        })

        signs.refresh_current_buffer()

        local extmarks = vim.api.nvim_buf_get_extmarks(0, signs.namespace(), 0, -1, { details = true })

        assert.are.equal(1, #extmarks)
        assert.are.equal(1, extmarks[1][2])
        assert.are.equal("N", vim.trim(extmarks[1][4].sign_text))

        vim.cmd("silent! bwipe!")
    end)

    it("formats fzf entries", function()
        local entries = ui.entries({
            {
                file_path = "lua/example.lua",
                line = 12,
                col = 3,
                comment = "useful note",
            },
        })

        assert.are.equal("lua/example.lua:12:4  useful note", ui.strip_ansi(entries[1]))
    end)

    it("finds colored fzf entries by their plain text", function()
        local entries = ui.entries({
            {
                file_path = "lua/example.lua",
                line = 12,
                col = 3,
                comment = "useful note",
            },
        })

        assert.are.equal(1, ui.entry_index(entries, ui.strip_ansi(entries[1])))
    end)

    it("builds a file preview entry for a mark", function()
        local repo = path("repo")
        local preview = ui.preview_entry({
            file_path = "lua/example.lua",
            line = 3,
            col = 2,
        }, {
            repo_root = repo,
        })

        assert.are.same({
            path = vim.fs.joinpath(repo, "lua", "example.lua"),
            line = 3,
            col = 3,
        }, preview)
    end)
end)
