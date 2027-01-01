# Neovim Config

## Overview

- Leader: `<Space>`
- Standalone Neovim 0.12+ config. `lazy.nvim` loads the specs in `lua/plugins/` directly.
- Verified on Neovim 0.13.0. Homebrew supplies `neovim` and `tree-sitter-cli`.
- Lazy.nvim rocks support is enabled for Neorg dependencies.
- Tree-sitter: `nvim-treesitter` main branch for Neovim 0.12+, with the `tree-sitter` CLI managed by `Brewfile`.
- `:TSInstallAll` installs every parser listed in `lua/plugins/nvim-treesitter.lua`.
- Tokyo Night (night), lualine and mini.tabline provide the theme, status line and buffer list.
- Bare `nvim` and `nvim .` start with `snacks.dashboard`
- `cd ~/neorg && nvim` and `nvim ~/neorg` open `~/neorg/index.norg`
- `<leader>e` toggles the [Snacks Explorer](https://github.com/folke/snacks.nvim/blob/main/docs/explorer.md) sidebar. `<leader>E` reveals the current file.

## Startup performance

- The tree opens on demand. `:edit path/to/directory` also opens it.
- `snacks.quickfile` draws a directly opened file early. `lua/autocmds.lua` schedules `User FirstFile` once when a regular file opens. Git signs, review notes, folding, context, breadcrumbs and the status line can then load without blocking the dashboard.
- Snacks uses the `bigfile` filetype above 1.5 MiB or 1,000 bytes per line on average. These buffers skip automatic Tree-sitter highlighting, language servers, completion, Git signs and folding providers. Reloading with `:edit` checks the size again.
- Neorg loads on `.norg` files or `:Neorg`. Completion loads on entering Insert mode or the command line.
- Use `nvim --startuptime /tmp/nvim-startup.log` to inspect the first redraw. Compare bare startup, directory startup and direct file opens separately. `:Lazy profile` shows plugin load times.

## Startup Dashboard

- The startup screen is powered by `snacks.dashboard`.
- Starting with a single directory argument keeps that directory as `cwd` and still opens the dashboard.
- Starting with the exact `~/neorg` directory opens `~/neorg/index.norg` instead of the dashboard.
- `Recent Projects` is inferred from the project roots of recently opened files.
- Selecting a project switches to that directory and immediately opens the file picker there.
- The startup shortcuts are intentionally minimal: find files, grep, recent files, config, and quit.
- Dashboard shortcuts are displayed on consecutive lines without blank rows between items.

## Project sessions

- Use `<leader>ss` to save your open files, tabs, splits and cursor positions. Save edits separately. Hidden buffers from other projects are excluded. Close temporary windows and windows from other projects first. Use `:args` to check for external files and `:argdelete` to remove them from the argument list.
- Use `<leader>sl` to restore that layout, including from the dashboard. Restoration replaces the current buffers and stops if any buffer has unsaved edits or a terminal is open.
- Sessions are manual. The first session command loads `mini.sessions`. Each Git worktree has one session across its branches, keyed by the working directory's Git root. Outside Git, the key is the working directory. Only `project-*.vim` files under `stdpath("data")/session` are loaded. Older sessions remain on disk. Save a new layout once to use the project filter.

## Neorg

- Neorg is installed via `nvim-neorg/neorg` and requires `luarocks`.
- The default Neorg workspace is `notes = ~/neorg`.
- The workspace index file is `~/neorg/index.norg`.
- Journal entries are stored under `~/neorg/journal` with the nested date strategy.
- Useful commands:
  - `:Neorg workspace` shows the current workspace.
  - `:Neorg workspace notes` switches to the notes workspace.
  - `:Neorg journal today` opens today's journal entry.
  - `:Neorg journal custom YYYY-mm-dd` opens a journal entry for a specific date.
  - `:Neorg journal toc open` opens the journal table of contents.
  - `:Neorg journal toc update` updates the journal table of contents.
- In `.norg` files, `<C-Space>` cycles TODO states.

## Reading and reviewing code

### Local review

Open the working tree with `<leader>Rr`, pick a branch with `<leader>Rb`, or browse commits with `<leader>Rc`. For a specific range, use `:Review commits origin/main..HEAD`. The review opens in a separate tab with read-only diff panes.

- Press `i` to comment on a line or selection and `F` for a whole file. In the popup, `Tab` changes the comment type and `Ctrl-S` saves the comment locally.
- Press `r` to mark a file or commit reviewed and advance. `Tab` and `Shift-Tab` skip reviewed entries. `[c` and `]c` cross file boundaries, and `gc` folds unchanged lines.
- Use `c` to list comments and `C` to copy Markdown and preview it. `q` also exports to the clipboard and closes the tab. Comments and review marks remain available after reopening.
- Use `:Review clear` to archive comments and clear marks when finished. Check `:Review preview` before sharing an export.

Comments and reviewed marks are stored per Git worktree and branch. A review tab stays tied to the worktree shown in CodeDiff, even after `:cd` or `:lcd`. `:Review branch feature/a main` uses the selected target (`feature/a`) even while on `main`. Working-tree and commit reviews use the checked-out branch, or the commit hash for a detached HEAD. A remote ref such as `origin/feature/a` has its own store. Previous shared files remain on disk and are not imported.

`lua/configs/review.lua` adapts the storage API of `review.nvim` 1.14.1. Check branch switching, export and clearing before changing the pinned version.

These notes stay in Neovim's data directory. They do not sync with Crit or GitHub.

### GitHub pull requests

Use `<leader>gP` to pick a PR with Snacks, or run `:Critique open https://github.com/OWNER/REPO/pull/123`. Critique uses the authenticated `gh` CLI, opens a cached worktree and changes Neovim's working directory to it. Use `:CodeDiff pr 123` for a quick diff without switching directories.

- Use `<leader>Pf` for the file list, `<leader>Pt` for open threads and `<leader>Ps` to toggle changes since your last review.
- `<leader>Pv` changes the file's Viewed status on GitHub. Use `<leader>gr` on a line or selection to comment. Saving an inline draft with `:w` sends it to your pending GitHub review. Use `:Critique submit` to publish the review.
- In a changed PR file, `:w` previews edits as suggestions. Confirm only when you want to send them. Use `:Critique link` for a permalink to the displayed PR revision.

### Reading shortcuts

| Keys | Action |
| --- | --- |
| `<leader>;` | Pick a component in the Dropbar breadcrumb |
| `gai` / `gao` | Browse incoming / outgoing calls when supported by the LSP server |
| `<leader>mn` / `<leader>md` | Add or edit / delete a branch-local Haunt bookmark |
| `<leader>mm` / `<leader>mt` | Search bookmarks / toggle the annotation at the cursor |
| `[H` / `]H` | Jump to the previous / next bookmark |
| `<leader>fv` | Pick a visited file in the current directory's visit history |
| `<leader>m+` / `<leader>m-` / `<leader>ml` | Add / remove a file label or browse by label |
| `<leader>Rn` / `<leader>Rl` / `<leader>Re` | Add a local review note, list comments or export Markdown |

## Formatting

Files are saved explicitly with `:w`, `Ctrl-S` or `<leader>ww`. Leaving Insert mode and switching applications leave edits in memory. Saving does not run a formatter. Use `<leader>fm` in Normal or Visual mode to format on demand.

- Formatter selection is project-aware (see `lua/plugins/conform.lua`).
- JS/TS: Biome > oxfmt > oxlint > ESLint > Prettier (first available).
- JSON: dprint > Biome > Prettier (first available).
- HTML/CSS/Markdown/YAML/TOML: dprint > Prettier (first available).
- Python: isort + black when configured; otherwise ruff format if only ruff is configured.
- Biome/dprint/oxfmt/oxlint/eslint/prettierd run only when a config is present (`biome.json*`, `dprint.json*`, `.oxfmtrc.json*`, `.oxlintrc*`, `oxlint.config.*`, `.eslintrc*`, `eslint.config.*`, `.prettierrc*`, `prettier.config.*`, or `package.json` with `eslintConfig` / `oxlint` / `prettier`).
- `prettier` runs as a final fallback even without a config.
- Python lint: ruff > flake8 (first available by config).
- JS/TS lint: eslint_d when ESLint config is present.

## Keybindings

### Custom overrides and plugin-generated maps

| Category     | Keys                | Description                                           |
| ------------ | ------------------- | ----------------------------------------------------- |
| Basic        | `;`                 | Command line                                          |
| Basic        | `<Esc>`             | Clear multicursor/search highlight                    |
| Completion   | Insert `<Tab>`      | Accept selected or first completion                   |
| Movement     | Insert `<C-p>`      | Move up                                               |
| Movement     | Insert `<C-n>`      | Move down                                             |
| Movement     | Insert `<C-b>`      | Move left                                             |
| Movement     | Insert `<C-f>`      | Move right                                            |
| Explorer     | `<C-h>`             | Focus the tree from the editor immediately to its right |
| Explorer     | `<C-w>l`            | Return to the editor on the right                     |
| Explorer     | `/` or `i`          | Focus the search field                                |
| Explorer     | `Esc` then `/`      | Return to the tree from the search field              |
| Explorer     | `<C-l>` / `l` / `Enter` | Toggle a directory or open a file in the tree      |
| Explorer     | `<C-h>` / `h`       | Collapse the current or parent directory in the tree  |
| Explorer     | `H` / `I`           | Toggle hidden / Git-ignored files                      |
| Explorer     | `P`                 | Toggle preview                                        |
| Explorer     | `[g` / `]g`         | Previous / next Git change                             |
| Save/Quit    | `<leader>ww`        | Save                                                  |
| Buffer       | `<leader>bb`        | New buffer                                            |
| Buffer       | `<leader>bn`        | Next buffer                                           |
| Buffer       | `<leader>bp`        | Previous buffer                                       |
| Buffer       | `<leader>bd`        | Close buffer and keep the split layout                |
| Buffer       | `<leader>bD`        | Force delete buffer                                   |
| Buffer       | `<leader>bl`        | Last buffer                                           |
| Buffer       | `<leader>br`        | Reload current buffer                                 |
| Buffer       | `<leader>bo`        | Delete other buffers                                  |
| Split        | `<leader>-`         | Horizontal split                                      |
| Split        | `<leader>\`         | Vertical split                                        |
| Editing      | `J`                 | Join arguments in brackets, otherwise native line join |
| Editing      | `gS`                | Toggle split/join arguments (`mini.splitjoin`)        |
| Editing      | `<leader>a`         | Align without preview (`mini.align`)                  |
| Editing      | `<leader>A`         | Align with preview (`mini.align`)                     |
| Window       | `<C-h>`             | Move left (smart-splits) outside the Explorer tree    |
| Window       | `<C-j>`             | Move down window (smart-splits)                       |
| Window       | `<C-k>`             | Move up window (smart-splits)                         |
| Window       | `<C-l>`             | Move right (smart-splits) outside the Explorer tree   |
| Line Move    | Visual `<C-j>`      | Move selection down                                   |
| Line Move    | Visual `<C-k>`      | Move selection up                                     |
| Line Move    | Normal `<M-l>`      | Move current line right (`mini.move`)                 |
| Line Move    | Normal `<M-j>`      | Move current line down (`mini.move`)                  |
| Line Move    | Normal `<M-k>`      | Move current line up (`mini.move`)                    |
| Line Move    | Visual `<M-h>`      | Move selection left (`mini.move`)                     |
| Line Move    | Visual `<M-l>`      | Move selection right (`mini.move`)                    |
| Line Move    | Visual `<M-j>`      | Move selection down (`mini.move`)                     |
| Line Move    | Visual `<M-k>`      | Move selection up (`mini.move`)                       |
| Git          | `<leader>gg`        | LazyGit                                |
| Git          | `<leader>gl`        | LazyGit log                            |
| Git          | `<leader>gf`        | LazyGit current file history            |
| Git          | `<leader>gd`        | CodeDiff worktree                      |
| Git          | `<leader>gD`        | CodeDiff previous commit               |
| Git          | `<leader>gs`        | CodeDiff staged                        |
| Git          | `<leader>gh`        | File history                           |
| Git          | `<leader>gH`        | Branch history                         |
| Git          | `<leader>gm`        | Diff against origin/HEAD, main or master (in order) |
| Git          | `<leader>gP`        | Pick a GitHub PR to review             |
| Git          | `<leader>gr`        | Comment on a PR line or selection      |
| Git          | `<leader>gL`        | Git history for the current line       |
| Git          | Visual `<leader>gh` | Git history for selected lines         |
| Git          | `<leader>gy`        | Copy permalink to line or selection    |
| Git          | `<leader>gq`        | CodeDiff close (diff view only)         |
| Git          | `<leader>gt`        | Git status or CodeDiff panel in explorer |
| Git          | `<leader>cm`        | Git commits                            |
| Terminal     | `<leader>pt`        | Pick a hidden terminal                 |
| Git          | `<leader>gp`        | Preview hunk                           |
| Git          | `<leader>gb`        | Blame line                             |
| Git          | `<leader>ga`        | Blame column                           |
| Git          | `]c`                | Next hunk                              |
| Git          | `[c`                | Previous hunk                          |
| Search       | `<leader><leader>`  | Smart Find                             |
| Search       | `<leader>ff`        | Files                                  |
| Search       | `<leader>fg`        | Git files                              |
| Search       | `<leader>fw`        | Grep                                   |
| Search       | `<leader>fb`        | Buffers                                |
| Search       | `<leader>fr`        | Recent files                           |
| Search       | `<leader>fh`        | Help pages                             |
| Search       | `<leader>fo`        | Recent files                           |
| Search       | `<leader>fl`        | Buffer lines                           |
| Search       | `<leader>fz`        | Grep buffers                           |
| Search       | `<leader>ma`        | Marks                                  |
| Search       | `<leader>fa`        | Find all (hidden, ignored)             |
| Explorer     | `<leader>e`         | Toggle tree (dotfiles visible by default) |
| Explorer     | `<leader>E`         | Reveal current file                    |
| Search       | `<leader>ft`        | Search project TODO markers            |
| Flash        | `s`                 | Flash jump                             |
| Flash        | `S`                 | Flash treesitter                       |
| Flash        | `r`                 | Flash remote                           |
| Flash        | `R`                 | Flash treesitter search                |
| Flash        | `:<C-s>`            | Flash search toggle                    |
| Search       | `*`                 | Search word (no jump)                  |
| Search       | `g*`                | Search partial word without jumping    |
| Search       | Visual `g*`         | Search selection without jumping       |
| Folds        | `zR`                | Open all folds (UFO)                   |
| Folds        | `zM`                | Close all folds (UFO)                  |
| Trouble      | `<leader>xx`        | Diagnostics                            |
| Trouble      | `<leader>xX`        | Buffer diagnostics                     |
| Trouble      | `<leader>cs`        | Symbols                                |
| Trouble      | `<leader>cl`        | LSP references and definitions (right) |
| Trouble      | `<leader>xL`        | Location list                          |
| Trouble      | `<leader>xQ`        | Quickfix list                          |
| LSP          | `gd`                | Definition                             |
| LSP          | `gD`                | Declaration                            |
| LSP          | `gI`                | Implementation                         |
| LSP          | `gy`                | Type definition                        |
| LSP          | `gR`                | References                             |
| LSP          | `<leader>ca`        | Code Action                            |
| LSP          | `<leader>o`         | Code Action                            |
| LSP          | `<leader>ra`        | Rename (IncRename)                     |
| LSP          | `<leader>ld`        | Line diagnostics                       |
| LSP          | `[d`                | Previous diagnostic                    |
| LSP          | `]d`                | Next diagnostic                        |
| LSP          | `<leader>ls`        | Document symbols                       |
| LSP          | `<leader>lS`        | Workspace symbols                      |
| LSP          | `K`                 | Hover                                  |
| LSP          | `gh`                | Hover                                  |
| Treesitter   | `af` / `if`         | Function outer/inner                   |
| Treesitter   | `ac` / `ic`         | Class outer/inner                      |
| Treesitter   | `aa` / `ia`         | Parameter outer/inner                  |
| Overlook     | `<leader>pd`        | Peek definition                        |
| Overlook     | `<leader>pp`        | Peek cursor                            |
| Overlook     | `<leader>pu`        | Restore popup                          |
| Overlook     | `<leader>pU`        | Restore all popups                     |
| Overlook     | `<leader>pc`        | Close all popups                       |
| Overlook     | `<leader>pf`        | Switch focus                           |
| Overlook     | `<leader>ps`        | Open in split                          |
| Overlook     | `<leader>pv`        | Open in vsplit                         |
| MultiCursor  | `<C-g>`             | Add next match (multicursor.nvim)      |
| Substitute   | `<leader>sr`        | Replace operator                       |
| Substitute   | `<leader>sR`        | Replace line                           |
| Substitute   | Visual `<leader>sr` | Replace selection                      |

Use `grr` for Neovim's built-in LSP references. For explicit hunk changes, use `:Gitsigns stage_hunk` or `:Gitsigns reset_hunk`.

### Built-in and UI mappings

| Category  | Keys         | Description                  |
| --------- | ------------ | ---------------------------- |
| Basic     | `<Esc>`      | Clear search highlight       |
| Basic     | `<C-s>`      | Save                         |
| Basic     | `<C-c>`      | Copy all                     |
| Display   | `<leader>n`  | Toggle line numbers          |
| Display   | `<leader>rn` | Toggle relative numbers      |
| UI        | `<leader>ch` | Search keymaps               |
| LSP       | `<leader>ds` | Diagnostic loclist           |
| Comment   | `<leader>/`  | Toggle comment               |
| Terminal  | `<leader>h`  | New terminal (horizontal)    |
| Terminal  | `<leader>v`  | New terminal (vertical)      |
| Terminal  | `<A-h>`      | Toggle terminal (horizontal) |
| Terminal  | `<A-v>`      | Toggle terminal (vertical)   |
| Terminal  | `<A-i>`      | Toggle terminal (float)      |
| Terminal  | `<C-x>`      | Exit terminal mode           |
| WhichKey  | `<leader>wK` | WhichKey list                |
| WhichKey  | `<leader>wk` | WhichKey query               |
| Theme     | `<leader>th` | Theme picker                 |
| Buffers   | `<tab>`      | Next buffer                  |
| Buffers   | `<S-tab>`    | Previous buffer              |

## Plugins

**Base**

- `folke/lazy.nvim`
- `folke/tokyonight.nvim`, `nvim-lualine/lualine.nvim`, `nvim-tree/nvim-web-devicons`
- `folke/which-key.nvim`

**Completion**

- `saghen/blink.cmp` (1.x) with LSP, LuaSnip, buffer and path sources.
- In Insert mode, `<Tab>` accepts the selected item or the first suggestion. With no suggestions it keeps the usual indentation behavior.
- In the command line, the menu opens automatically and `<Tab>` shows or accepts a suggestion.

**LSP/Format/Lint**

- `neovim/nvim-lspconfig` and `mason-org/mason.nvim`
- `stevearc/conform.nvim`
- `mfussenegger/nvim-lint`

Install the language servers enabled in `lua/plugins/nvim-lspconfig.lua` on a new machine with

```vim
:MasonInstall lua-language-server pyright vtsls eslint-lsp json-lsp html-lsp css-lsp
```

ESLint also needs a project-local ESLint installation and configuration. Use `:checkhealth vim.lsp` in a source buffer to check which servers are attached.

**Python/Venv**

- `linux-cultist/venv-selector.nvim`
- `venv-selector.nvim` keeps `vim.notify` owned by `noice.nvim` (`override_notify = false`) to avoid notification handler conflicts

**Search/File**

- `folke/snacks.nvim` (including Explorer, grep, terminal, indent guides and dashboard)

**Git**

- `lewis6991/gitsigns.nvim`
- `esmuellert/codediff.nvim`
- `Yu-Leo/blame-column.nvim`
- `georgeguimaraes/review.nvim`
- `BSchrift/critique.nvim`

**UI/Editing**

- `nvim-neorg/neorg`
- `folke/noice.nvim`, `MunifTanjim/nui.nvim`
- `folke/trouble.nvim`
- `folke/flash.nvim`
- `jake-stewart/multicursor.nvim`
- `nvim-mini/mini.nvim` (`mini.align`, `mini.cursorword`, `mini.extra`, `mini.hipatterns`, `mini.tabline`, `mini.move`, `mini.splitjoin`, `mini.sessions`, `mini.visits`)
- `kevinhwang91/nvim-bqf`
- `kevinhwang91/nvim-ufo`, `kevinhwang91/promise-async`
- `gbprod/substitute.nvim`
- `kylechui/nvim-surround`
- `smjonas/inc-rename.nvim`
- `WilliamHsieh/overlook.nvim`
- `Bekaboo/dropbar.nvim`
- `TheNoeTrevino/haunt.nvim`
- [`modes.nvim`](https://git.sr.ht/~mellow/modes.nvim) (SourceHut)
- `TaDaa/vimade`
- `keaising/im-select.nvim`
- `smart-splits-nvim/smart-splits.nvim`, `smart-splits-nvim/backend-wezterm`
- `andymass/vim-matchup`
- `nvim-treesitter/nvim-treesitter`
- `nvim-treesitter/nvim-treesitter-textobjects`
- `JoosepAlviste/nvim-ts-context-commentstring`
- `windwp/nvim-ts-autotag`
- `nvim-treesitter/nvim-treesitter-context`

## Mini Module Scope

- Enabled: `mini.align`, `mini.cursorword`, `mini.extra`, `mini.hipatterns`, `mini.tabline`, `mini.move`, `mini.splitjoin`, `mini.sessions`, `mini.visits`
- `mini.move` keeps default mappings except Normal `<M-h>`, which stays bound to the horizontal terminal toggle.
- A single window-local match highlights trailing whitespace, including full-width spaces (`U+3000`).

## Plugin integrations

- `mini.hipatterns` highlights task markers. `<leader>ft` uses Snacks grep to find markers such as `TODO:` and `FIXME:` across the project.
- Selecting a commit in a Snacks Git history picker opens CodeDiff history without changing the working tree.
- Snacks provides notifications, pickers and lazygit integration. Noice handles message routing, the command line, hover and automatic signature help.
- Neovim handles `*` and `g*` without moving the cursor to the next match. Use `n` and `N` to navigate matches.
- The built-in `[d` and `]d` mappings accept a count and show diagnostic details after each jump.
- CodeDiff v4 replaces Diffview. Existing Git prefixes stay the same; `<leader>gq` closes a CodeDiff view and `<leader>gt` toggles the file panel in its explorer view.
- CodeDiff downloads its native diff library on first use.
- `nvim-surround` v4 keeps the core `ys`, `ds`, and `cs` operations.
- `modes.nvim` loads automatically from SourceHut and derives mode colors from the active theme; the previous `setup()` options are no longer used.
- In Rex, smart-splits v3 moves between Neovim windows first. At an edge, normal-mode `Ctrl+H/J/K/L` moves to the adjacent Rex pane without wrapping. This requires `REX_BLOCK` and the `rex` CLI outside tmux. The [Rex configuration](../rex/README.md) binds the same keys in fish and sets Option to send Alt for terminal toggles.
- Smart-splits enables its WezTerm backend only when both `WEZTERM_PANE` and `SMART_SPLITS_WEZTERM` are available. `.config/wezterm/wezterm.lua` loads the matching GUI plugin and blocks pane navigation while zoomed. Start a new WezTerm window after reloading its config to enable cross-pane navigation. Without a detected backend, movement stays within Neovim.
