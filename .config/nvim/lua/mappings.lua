local map = vim.keymap.set

-- Helpers
local function module_call(mod, method, ...)
  local args = { ... }
  return function()
    local target = require(mod)
    for key in string.gmatch(method, "[^%.]+") do
      target = target[key]
    end
    target(unpack(args))
  end
end

local function multicursor_call(method, ...)
  local args = { ... }
  return function()
    local ok, mc = pcall(require, "multicursor-nvim")
    if not ok then
      return
    end
    mc[method](unpack(args))
  end
end

local function native_join_keys()
  return "J"
end

local function smart_join_keys()
  if vim.v.count > 0 then
    return native_join_keys()
  end

  local ok, splitjoin = pcall(require, "mini.splitjoin")
  if not ok then
    return native_join_keys()
  end

  local _, helper = debug.getupvalue(splitjoin.operator, 2)
  if type(helper) ~= "table" then
    return native_join_keys()
  end

  local opts = helper.get_opts()
  local region = helper.find_smallest_bracket_region(opts.position, opts.detect.brackets)
  if region == nil or #helper.find_join_positions(region) == 0 then
    return native_join_keys()
  end

  -- Use splitjoin's operator mapping path so `.` repeat keeps working.
  return splitjoin.operator "join" .. " "
end

local function close_other_buffers()
  local current = vim.api.nvim_get_current_buf()
  local closed = 0
  local skipped = 0

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if buf ~= current and vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buflisted then
      if vim.bo[buf].modified then
        skipped = skipped + 1
      else
        local ok = pcall(vim.api.nvim_buf_delete, buf, { force = false })
        if ok then
          closed = closed + 1
        else
          skipped = skipped + 1
        end
      end
    end
  end

  if skipped > 0 then
    vim.notify(
      ("Closed %d buffer(s), skipped %d modified/locked buffer(s)"):format(closed, skipped),
      vim.log.levels.INFO
    )
  else
    vim.notify(("Closed %d buffer(s)"):format(closed), vim.log.levels.INFO)
  end
end

-- Basics
map("n", "<C-s>", "<cmd>write<cr>", { desc = "Save" })
map("n", "<C-c>", "<cmd>%y+<cr>", { desc = "Copy File" })
map("n", "<leader>n", "<cmd>setlocal number!<cr>", { desc = "Toggle Line Numbers" })
map("n", "<leader>rn", "<cmd>setlocal relativenumber!<cr>", { desc = "Toggle Relative Numbers" })
map("n", "<leader>ch", module_call("snacks", "picker.keymaps"), { desc = "Find Keymaps" })
map("n", "<leader>th", module_call("snacks", "picker.colorschemes"), { desc = "Pick Colorscheme" })
map("n", "<leader>wK", "<cmd>WhichKey<cr>", { desc = "Show Keymaps" })
map("n", "<leader>wk", ":WhichKey ", { desc = "Query Keymaps" })
map("n", "<leader>/", "gcc", { remap = true, desc = "Toggle Comment" })
map("x", "<leader>/", "gc", { remap = true, desc = "Toggle Comment" })
map("n", "<leader>ds", vim.diagnostic.setloclist, { desc = "Diagnostic Location List" })
map("n", ";", ":", { desc = "CMD enter command mode" })

-- Insert mode cursor moves
map("i", "<C-e>", "<End>", { desc = "Move to end of line" })
map("i", "<C-h>", "<Left>", { desc = "Move cursor left" })
map("i", "<C-l>", "<Right>", { desc = "Move cursor right" })
map("i", "<C-j>", "<Down>", { desc = "Move cursor down" })
map("i", "<C-k>", "<Up>", { desc = "Move cursor up" })
map("i", "<C-p>", "<Up>", { desc = "Move cursor up" })
map("i", "<C-n>", "<Down>", { desc = "Move cursor down" })
map("i", "<C-b>", "<Left>", { desc = "Move cursor left" })
map("i", "<C-f>", "<Right>", { desc = "Move cursor right" })

-- Save
map("n", "<leader>ww", "<cmd>w<cr>", { desc = "Save" })
map({ "n", "x" }, "<leader>fm", module_call("conform", "format", { lsp_format = "fallback" }), { desc = "Format" })

-- Buffers
map("n", "<Tab>", "<cmd>bnext<cr>", { desc = "Next Buffer" })
map("n", "<S-Tab>", "<cmd>bprevious<cr>", { desc = "Previous Buffer" })
map("n", "<leader>bb", "<cmd>enew<cr>", { desc = "Buffer: New" })
map("n", "<leader>bn", "<cmd>bnext<cr>", { desc = "Buffer: Next" })
map("n", "<leader>bp", "<cmd>bprevious<cr>", { desc = "Buffer: Prev" })
map("n", "<leader>bd", module_call("snacks", "bufdelete.delete"), { desc = "Buffer: Delete" })
map("n", "<leader>bD", "<cmd>bdelete!<cr>", { desc = "Buffer: Force Delete" })
map("n", "<leader>bl", "<cmd>b#<cr>", { desc = "Buffer: Last" })
map("n", "<leader>br", "<cmd>edit<cr>", { desc = "Buffer: Reload" })
map("n", "<leader>bo", close_other_buffers, { desc = "Buffer: Delete Others" })

-- Window splits / move
map("n", "<leader>-", "<cmd>split<cr>", { desc = "Split Below" })
map("n", "<leader>\\", "<cmd>vsplit<cr>", { desc = "Split Right" })
map("n", "J", smart_join_keys, { desc = "Join line or arguments", expr = true })
map("n", "<C-h>", module_call("smart-splits", "move_cursor_left"), { desc = "Go to left window" })
map("n", "<C-j>", module_call("smart-splits", "move_cursor_down"), { desc = "Go to lower window" })
map("n", "<C-k>", module_call("smart-splits", "move_cursor_up"), { desc = "Go to upper window" })
map("n", "<C-l>", module_call("smart-splits", "move_cursor_right"), { desc = "Go to right window" })

-- Move lines/blocks
map("v", "<C-j>", ":m '>+1<cr>gv=gv", { desc = "Move selection down" })
map("v", "<C-k>", ":m '<-2<cr>gv=gv", { desc = "Move selection up" })

-- Git
map("n", "<leader>gv", function()
  local file = vim.api.nvim_buf_get_name(0)
  local root = vim.fs.root(0, ".git")
  if not root then
    vim.notify("Dffy: no Git worktree found", vim.log.levels.WARN)
    return
  end
  local cmd = { "dffy", "--watch" }
  local path = vim.bo.buftype == "" and vim.fs.relpath(root, file)
  if path and vim.fn.filereadable(file) == 1 then
    vim.list_extend(cmd, { "--goto", path .. ":" .. vim.fn.line "." })
  end
  require("snacks").terminal(cmd, { cwd = root, win = { position = "float" } })
end, { desc = "Git: Dffy at Cursor" })
map("n", "<leader>gd", "<cmd>CodeDiff<cr>", { desc = "Git Diff (Working Tree)" })
map("n", "<leader>gD", "<cmd>CodeDiff HEAD~1<cr>", { desc = "Git Diff (Prev Commit)" })
map("n", "<leader>gh", "<cmd>CodeDiff history %<cr>", { desc = "Git File History" })
map("x", "<leader>gh", ":CodeDiff history<cr>", { desc = "Git History of Selection" })
map("n", "<leader>gL", module_call("snacks", "picker.git_log_line"), { desc = "Git Line History" })
map({ "n", "x" }, "<leader>gy", function()
  require("snacks").gitbrowse {
    what = "permalink",
    notify = false,
    open = function(url)
      vim.fn.setreg("+", url)
      vim.notify "Copied permalink"
    end,
  }
end, { desc = "Copy Git Permalink" })
map("n", "<leader>gH", "<cmd>CodeDiff history<cr>", { desc = "Git Branch History" })
map("n", "<leader>gs", "<cmd>CodeDiff --staged<cr>", { desc = "Git Diff (Staged)" })
map("n", "<leader>gm", function()
  local refs = { "origin/HEAD", "main", "master" }
  for _, ref in ipairs(refs) do
    if vim.system({ "git", "rev-parse", "--verify", "--quiet", ref .. "^{commit}" }):wait().code == 0 then
      vim.cmd.CodeDiff { args = { ref .. "...HEAD" } }
      return
    end
  end
  vim.notify("No default branch found. Use :CodeDiff <base>...HEAD", vim.log.levels.WARN)
end, { desc = "Git Diff (Default Branch)" })
map("n", "<leader>gp", module_call("gitsigns", "preview_hunk"), { desc = "Git: Preview Hunk" })
map("n", "<leader>gb", module_call("snacks", "git.blame_line"), { desc = "Git: Blame Line" })
map("n", "<leader>ga", "<cmd>BlameColumnToggle<cr>", { desc = "Git: Blame Column" })
map("n", "]c", function()
  if vim.wo.diff then
    return "]c"
  end
  require("gitsigns").nav_hunk "next"
  return "<Ignore>"
end, { desc = "Git: Next Hunk", expr = true })
map("n", "[c", function()
  if vim.wo.diff then
    return "[c"
  end
  require("gitsigns").nav_hunk "prev"
  return "<Ignore>"
end, { desc = "Git: Prev Hunk", expr = true })

-- Snacks picker
map("n", "<leader>cm", module_call("snacks", "picker.git_log"), { desc = "Git Commits" })
map("n", "<leader>gt", module_call("snacks", "picker.git_status"), { desc = "Git Status" })
map("n", "<leader>pt", function()
  require("snacks").picker.buffers {
    title = "Hidden Terminals",
    hidden = true,
    filter = {
      filter = function(item)
        return item.buftype == "terminal" and item.info.hidden == 1
      end,
    },
  }
end, { desc = "Hidden Terminals" })
map("n", "<leader><leader>", module_call("snacks", "picker.smart", { hidden = true }), { desc = "Smart Find Files" })
map("n", "<leader>ff", module_call("snacks", "picker.files", { hidden = true }), { desc = "Find Files" })
map("n", "<leader>fg", module_call("snacks", "picker.git_files"), { desc = "Find Git Files" })
map("n", "<leader>fw", module_call("snacks", "picker.grep"), { desc = "Grep" })
map("n", "<leader>fb", module_call("snacks", "picker.buffers"), { desc = "Buffers" })
map("n", "<leader>fr", module_call("snacks", "picker.recent"), { desc = "Recent" })
map("n", "<leader>fh", module_call("snacks", "picker.help"), { desc = "Help Pages" })
map("n", "<leader>fo", module_call("snacks", "picker.recent"), { desc = "Recent Files" })
map("n", "<leader>fl", module_call("snacks", "picker.lines"), { desc = "Buffer Lines" })
map("n", "<leader>fz", module_call("snacks", "picker.grep_buffers"), { desc = "Grep Buffers" })
map("n", "<leader>ma", module_call("snacks", "picker.marks"), { desc = "Marks" })
map(
  "n",
  "<leader>fa",
  module_call("snacks", "picker.files", { hidden = true, ignored = true, follow = true }),
  { desc = "Find All Files" }
)

-- File tree
map("n", "<leader>e", module_call("snacks", "explorer.open"), { desc = "Toggle File Tree" })
map("n", "<leader>E", module_call("snacks", "explorer.reveal"), { desc = "Reveal Current File" })

-- Terminals
map("t", "<C-x>", "<C-\\><C-n>", { desc = "Leave Terminal Mode" })
map("n", "<leader>h", "<cmd>split | terminal<cr>i", { desc = "New Horizontal Terminal" })
map("n", "<leader>v", "<cmd>vsplit | terminal<cr>i", { desc = "New Vertical Terminal" })
for id, terminal in ipairs { { "<A-h>", "bottom" }, { "<A-v>", "right" }, { "<A-i>", "float" } } do
  local key, position = unpack(terminal)
  map({ "n", "t" }, key, function()
    require("snacks").terminal.toggle(nil, { count = id, win = { position = position } })
  end, { desc = "Toggle Terminal (" .. position .. ")" })
end

-- Flash
map({ "n", "x", "o" }, "s", module_call("flash", "jump"), { desc = "Flash" })
map({ "n", "x", "o" }, "S", module_call("flash", "treesitter"), { desc = "Flash Treesitter" })
map("o", "r", module_call("flash", "remote"), { desc = "Remote Flash" })
map({ "o", "x" }, "R", module_call("flash", "treesitter_search"), { desc = "Treesitter Search" })
map("c", "<C-s>", module_call("flash", "toggle"), { desc = "Toggle Flash Search" })

-- Multi-cursor (multicursor.nvim)
map("n", "<C-g>", multicursor_call("matchAddCursor", 1), { desc = "MultiCursor: Add next match" })
map("x", "<C-g>", multicursor_call("matchAddCursor", 1), { desc = "MultiCursor: Add next match (visual)" })
map("n", "<Esc>", function()
  local mc = package.loaded["multicursor-nvim"]
  if mc and mc.hasCursors() then
    mc.clearCursors()
  end
  vim.cmd "nohlsearch"
end, { desc = "Esc: Clear multicursor/search highlight" })

-- Set the search pattern without jumping to the next match.
local function search_literal(text, whole_word)
  if text == "" then
    return
  end
  local pattern = vim.fn.escape(text, [[\/]]):gsub("\n", [[\n]])
  if whole_word and vim.fn.match(text, [[\k]]) >= 0 then
    pattern = [[\<]] .. pattern .. [[\>]]
  end
  pattern = [[\V]] .. pattern
  vim.fn.setreg("/", pattern)
  vim.fn.histadd("/", pattern)
  vim.v.hlsearch = 1
end

map("n", "*", function()
  search_literal(vim.fn.expand "<cword>", true)
end, { desc = "Search whole word" })
map("n", "g*", function()
  search_literal(vim.fn.expand "<cword>")
end, { desc = "Search word (partial)" })
map("x", "g*", function()
  local lines = vim.fn.getregion(vim.fn.getpos "v", vim.fn.getpos ".", { type = vim.fn.mode() })
  search_literal(table.concat(lines, "\n"))
  return "<Esc>"
end, { expr = true, desc = "Search selection (partial)" })

-- Folds
map("n", "zR", module_call("ufo", "openAllFolds"), { desc = "Open all folds (UFO)" })
map("n", "zM", module_call("ufo", "closeAllFolds"), { desc = "Close all folds (UFO)" })

-- Local review
map("n", "<leader>Rr", "<cmd>Review<cr>", { desc = "Review Working Tree" })
map("n", "<leader>Rb", "<cmd>Review branch<cr>", { desc = "Review Branch" })
map("n", "<leader>Rc", "<cmd>Review commits<cr>", { desc = "Review Commits" })
map({ "n", "x" }, "<leader>Rn", ":Review note<cr>", { desc = "Review Note" })
map("n", "<leader>Rl", "<cmd>Review list<cr>", { desc = "List Review Comments" })
map("n", "<leader>Re", "<cmd>Review export<cr>", { desc = "Copy Review as Markdown" })

-- GitHub reviews
map("n", "<leader>gP", function()
  require("snacks").picker.gh_pr {
    confirm = function(picker, item)
      if item and item.url then
        picker:close()
        vim.cmd.Critique { args = { "open", item.url } }
      end
    end,
  }
end, { desc = "Open GitHub PR in Critique" })
map({ "n", "x" }, "<leader>gr", ":Critique comment<cr>", { desc = "PR Review Comment" })
map("n", "<leader>Pf", "<cmd>Critique files<cr>", { desc = "PR Files" })
map("n", "<leader>Pt", "<cmd>Critique threads<cr>", { desc = "Open PR Threads" })
map("n", "<leader>Ps", "<cmd>Critique since<cr>", { desc = "Changes Since Last Review" })
map("n", "<leader>Pv", "<cmd>Critique viewed<cr>", { desc = "Toggle Viewed on GitHub" })

-- Project sessions
map("n", "<leader>ss", module_call("sessions", "save"), { desc = "Save Project Session" })
map("n", "<leader>sl", module_call("sessions", "load"), { desc = "Load Project Session" })

-- Reading and navigation
map("n", "<leader>;", module_call("dropbar.api", "pick"), { desc = "Pick Breadcrumb" })
map("n", "<leader>mn", "<cmd>HauntAnnotate<cr>", { desc = "Add or Edit Bookmark" })
map("n", "<leader>md", "<cmd>HauntDelete<cr>", { desc = "Delete Bookmark" })
map("n", "<leader>mm", "<cmd>HauntList<cr>", { desc = "Find Bookmarks" })
map("n", "<leader>mt", "<cmd>HauntToggle<cr>", { desc = "Toggle Bookmark Annotation" })
map("n", "[H", "<cmd>HauntPrev<cr>", { desc = "Previous Bookmark" })
map("n", "]H", "<cmd>HauntNext<cr>", { desc = "Next Bookmark" })
map("n", "<leader>fv", module_call("mini.visits", "select_path"), { desc = "Visited Files" })
map("n", "<leader>m+", module_call("mini.visits", "add_label"), { desc = "Add File Label" })
map("n", "<leader>m-", module_call("mini.visits", "remove_label"), { desc = "Remove File Label" })
map("n", "<leader>ml", module_call("mini.visits", "select_label", ""), { desc = "Find Files by Label" })

-- Trouble
map("n", "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", { desc = "Diagnostics (Trouble)" })
map("n", "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", { desc = "Buffer Diagnostics (Trouble)" })
map("n", "<leader>cs", "<cmd>Trouble symbols toggle focus=false<cr>", { desc = "Symbols (Trouble)" })
map(
  "n",
  "<leader>cl",
  "<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
  { desc = "LSP Definitions / References (Trouble)" }
)
map("n", "<leader>xL", "<cmd>Trouble loclist toggle<cr>", { desc = "Location List (Trouble)" })
map("n", "<leader>xQ", "<cmd>Trouble qflist toggle<cr>", { desc = "Quickfix List (Trouble)" })

-- LSP
map("n", "gai", module_call("snacks", "picker.lsp_incoming_calls"), { desc = "Incoming Calls" })
map("n", "gao", module_call("snacks", "picker.lsp_outgoing_calls"), { desc = "Outgoing Calls" })
map("n", "gd", module_call("snacks", "picker.lsp_definitions"), { desc = "LSP Definitions" })
map("n", "gD", module_call("snacks", "picker.lsp_declarations"), { desc = "LSP Declarations" })
map("n", "gI", module_call("snacks", "picker.lsp_implementations"), { desc = "LSP Implementations" })
map("n", "gy", module_call("snacks", "picker.lsp_type_definitions"), { desc = "LSP Type Definitions" })
map("n", "gR", module_call("snacks", "picker.lsp_references"), { desc = "LSP References" })
map("n", "<leader>ca", module_call("vim.lsp.buf", "code_action"), { desc = "LSP Code Action" })
map("n", "<leader>o", module_call("vim.lsp.buf", "code_action"), { desc = "LSP Code Action" })
map("n", "<leader>ra", function()
  return ":IncRename " .. vim.fn.expand "<cword>"
end, { expr = true, desc = "LSP Rename" })
map("n", "<leader>ld", vim.diagnostic.open_float, { desc = "Line Diagnostics" })
map("n", "<leader>ls", module_call("snacks", "picker.lsp_symbols"), { desc = "LSP Symbols" })
map("n", "<leader>lS", module_call("snacks", "picker.lsp_workspace_symbols"), { desc = "LSP Workspace Symbols" })
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local opts = { buffer = args.buf, desc = "LSP Hover" }
    local function lsp_map(key, fn, desc)
      map("n", key, fn, { buffer = args.buf, desc = desc })
    end
    lsp_map("<leader>wa", vim.lsp.buf.add_workspace_folder, "Add Workspace Folder")
    lsp_map("<leader>wr", vim.lsp.buf.remove_workspace_folder, "Remove Workspace Folder")
    lsp_map("<leader>wl", function()
      vim.print(vim.lsp.buf.list_workspace_folders())
    end, "List Workspace Folders")
    lsp_map("<leader>D", vim.lsp.buf.type_definition, "Type Definition")
    map("n", "K", vim.lsp.buf.hover, opts)
    map("n", "gh", vim.lsp.buf.hover, opts)
  end,
})

-- Treesitter textobjects
map(
  { "x", "o" },
  "af",
  module_call("nvim-treesitter-textobjects.select", "select_textobject", "@function.outer", "textobjects"),
  { desc = "TS Function outer" }
)
map(
  { "x", "o" },
  "if",
  module_call("nvim-treesitter-textobjects.select", "select_textobject", "@function.inner", "textobjects"),
  { desc = "TS Function inner" }
)
map(
  { "x", "o" },
  "ac",
  module_call("nvim-treesitter-textobjects.select", "select_textobject", "@class.outer", "textobjects"),
  { desc = "TS Class outer" }
)
map(
  { "x", "o" },
  "ic",
  module_call("nvim-treesitter-textobjects.select", "select_textobject", "@class.inner", "textobjects"),
  { desc = "TS Class inner" }
)
map(
  { "x", "o" },
  "aa",
  module_call("nvim-treesitter-textobjects.select", "select_textobject", "@parameter.outer", "textobjects"),
  { desc = "TS Parameter outer" }
)
map(
  { "x", "o" },
  "ia",
  module_call("nvim-treesitter-textobjects.select", "select_textobject", "@parameter.inner", "textobjects"),
  { desc = "TS Parameter inner" }
)

-- Overlook
map("n", "<leader>pd", module_call("overlook.api", "peek_definition"), { desc = "Overlook: Peek Definition" })
map("n", "<leader>pp", module_call("overlook.api", "peek_cursor"), { desc = "Overlook: Peek Cursor" })
map("n", "<leader>pu", module_call("overlook.api", "restore_popup"), { desc = "Overlook: Restore Popup" })
map("n", "<leader>pU", module_call("overlook.api", "restore_all_popups"), { desc = "Overlook: Restore All Popups" })
map("n", "<leader>pc", module_call("overlook.api", "close_all"), { desc = "Overlook: Close All" })
map("n", "<leader>pf", module_call("overlook.api", "switch_focus"), { desc = "Overlook: Switch Focus" })
map("n", "<leader>ps", module_call("overlook.api", "open_in_split"), { desc = "Overlook: Open In Split" })
map("n", "<leader>pv", module_call("overlook.api", "open_in_vsplit"), { desc = "Overlook: Open In VSplit" })

-- Substitute
map("n", "<leader>sr", module_call("substitute", "operator"), { desc = "Replace with register" })
map("n", "<leader>sR", module_call("substitute", "line"), { desc = "Replace line with register" })
map("x", "<leader>sr", module_call("substitute", "visual"), { desc = "Replace with register" })
