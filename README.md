# marks-with-comments.nvim

Add short comments to lines in a codebase, store them globally in sqlite, group them by git branch, and search them with [fzf-lua](https://github.com/ibhagwan/fzf-lua).

The UI is intentionally small: prompts use `vim.ui.input`, delete confirmation uses `vim.ui.select`, and mark listing uses one fzf picker.

## Requirements

- Neovim version `0.10.0` or higher
- [kkharji/sqlite.lua](https://github.com/kkharji/sqlite.lua)
- [nvim-lua/plenary.nvim](https://github.com/nvim-lua/plenary.nvim)
- [ibhagwan/fzf-lua](https://github.com/ibhagwan/fzf-lua)
- [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons) optional, for the note sign icon
- `git`

## Installation

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
    "fulopkovacs/marks-with-comments.nvim",
    dependencies = {
        "kkharji/sqlite.lua",
        "nvim-lua/plenary.nvim",
        "ibhagwan/fzf-lua",
    },
    config = function()
        require("marks-with-comments").setup()
    end,
}
```

For local development with `dev = true`:

```lua
{
    "fulopkovacs/marks-with-comments.nvim",
    dev = true,
    dependencies = {
        "kkharji/sqlite.lua",
        "nvim-lua/plenary.nvim",
        "ibhagwan/fzf-lua",
    },
    config = true,
}
```

## Usage

Default keymaps:

| Key | Action |
| --- | --- |
| `mt` | Toggle mark. Creates one if missing; asks before deleting an existing mark. |
| `mc` | Create mark at the current line. |
| `me` | Edit mark at the current line. |
| `md` | Delete mark at the current line. |
| `ml` | List marks for the current git branch. |

Commands:

```vim
:MarksWithCommentsCreate
:MarksWithCommentsEdit
:MarksWithCommentsDelete
:MarksWithCommentsToggle
:MarksWithCommentsList
```

From Lua:

```lua
require("marks-with-comments").create_mark()
require("marks-with-comments").edit_mark()
require("marks-with-comments").delete_mark()
require("marks-with-comments").toggle_mark()
require("marks-with-comments").list_marks()
```

## Configuration

```lua
require("marks-with-comments").setup({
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
})
```

The fzf picker styles the location and note with Neovim highlight groups, so colors follow your colorscheme and light/dark mode:

```lua
require("marks-with-comments").setup({
    picker = {
        highlights = {
            location = "Comment",
            note = "String",
        },
    },
})
```

By default, note signs use `📝`. If `nvim-web-devicons` is installed, they use `󰛓` instead. Set `signs.text` to override the icon:

```lua
require("marks-with-comments").setup({
    signs = {
        text = "N",
    },
})
```

Hide note signs entirely:

```lua
require("marks-with-comments").setup({
    signs = {
        enabled = false,
    },
})
```

Set any keymap to `false` to disable it:

```lua
require("marks-with-comments").setup({
    keymaps = {
        toggle = false,
    },
})
```

## Storage

Marks are stored in a global sqlite database at:

```text
stdpath("data")/marks-with-comments/marks.sqlite3
```

Uninstalling the plugin with your plugin manager does not remove this database. To delete all saved marks after uninstalling, remove the data directory manually.

```sh
# If you configured db_path, delete that path instead
rm -rf ~/.local/share/nvim/marks-with-comments
```

Each mark is scoped by:

- git repo root
- git branch
- relative file path
- line number

This means marks on `main` and `feature/my-change` are listed separately.

## Notes

- One mark is stored per repo, branch, file, and line.
- If the current buffer is not inside a git repo, marks are grouped under the current working directory and branch `NO_BRANCH`.
- In detached HEAD, marks are grouped under `detached:<short-sha>`.
- Marks are line-based. If code moves, the saved line may drift.

## Keymap Caveat

The default mappings are bare normal-mode mappings. They override Vim's built-in `m{char}` mark behavior for `mt`, `md`, `me`, `mc`, and `ml`. Override or disable them if you use those native marks.

## Development

Run tests:

```sh
make test
```

Check formatting:

```sh
make format-check
```
