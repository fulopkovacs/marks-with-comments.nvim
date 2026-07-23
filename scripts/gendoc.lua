vim.opt.rtp:prepend(".deps/docgen.nvim")
vim.opt.rtp:prepend(".")

vim.fn.mkdir("doc", "p")

-- selene: allow(mixed_table)
require("docgen").run({
    name = "marks-with-comments",
    description = "Comment marked lines and browse them with fzf-lua.",
    files = {
        {
            "./lua/marks-with-comments/init.lua",
            title = "API",
            tag = "marks-with-comments",
            fn_prefix = "marks-with-comments",
            fn_tag_prefix = "marks-with-comments",
        },
        {
            "./lua/marks-with-comments/config.lua",
            title = "Configuration",
            tag = "marks-with-comments-configuration",
            fn_prefix = "marks-with-comments.config",
            fn_tag_prefix = "marks-with-comments.config",
        },
    },
})
