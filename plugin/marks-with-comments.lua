if vim.g.loaded_marks_with_comments then
    return
end

vim.g.loaded_marks_with_comments = true

vim.api.nvim_create_user_command("MarksWithCommentsCreate", function()
    require("marks-with-comments").create_mark()
end, {})

vim.api.nvim_create_user_command("MarksWithCommentsEdit", function()
    require("marks-with-comments").edit_mark()
end, {})

vim.api.nvim_create_user_command("MarksWithCommentsDelete", function()
    require("marks-with-comments").delete_mark()
end, {})

vim.api.nvim_create_user_command("MarksWithCommentsToggle", function()
    require("marks-with-comments").toggle_mark()
end, {})

vim.api.nvim_create_user_command("MarksWithCommentsList", function()
    require("marks-with-comments").list_marks()
end, {})
