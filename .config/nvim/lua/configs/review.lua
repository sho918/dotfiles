-- review.nvim 1.14 has one store per checkout. Keep its locking, export and
-- archive code, and give both files the same branch-specific basename.
local M = {}

local function review_target()
  if not vim.t.review_active then
    return
  end
  -- A directory change must not redirect notes away from the displayed diff.
  local tab = vim.api.nvim_get_current_tabpage()
  local context = require("codediff.ui.lifecycle").get_git_context(tab)
  local root = context and context.git_root
  local explorer = require("review.hooks").get_explorer(tab)
  local ref = vim.tbl_get(explorer or {}, "data", "source_revisions", "modified")
  if ref == "WORKING" or ref == "HEAD" then
    ref = nil
  end
  return root and (vim.uv.fs_realpath(root) or root), ref
end

local head_files = {}
local function checkout_branch(root)
  if not head_files[root] then
    local head = vim.fs.joinpath(root, ".git", "HEAD")
    if not vim.uv.fs_stat(head) then
      local git = vim.system({ "git", "-C", root, "rev-parse", "--absolute-git-dir" }, { text = true }):wait()
      assert(git.code == 0, git.stderr)
      head = vim.fs.joinpath(vim.trim(git.stdout), "HEAD")
    end
    head_files[root] = head
  end
  local head = vim.fn.readfile(head_files[root], "", 1)[1]
  return head:match "^ref: refs/heads/(.+)$" or head
end

function M.setup(opts)
  local storage = require "review.storage"
  local store = require "review.store"
  local utils = require "review.utils"
  local directory = vim.fs.joinpath(vim.fn.stdpath "data", "review")
  local default_path = storage.get_storage_path
  local branch, basename

  local function select_branch()
    local root, target = review_target()
    root = root or utils.git_root()
    branch = root and (target or checkout_branch(root))
    local path = root and vim.fs.joinpath(directory, "branch-" .. vim.fn.sha256(root .. "\n" .. branch))
    if path == basename then
      return
    end
    basename = path
    local marks = require "review.marks"
    marks.clear_all()
    store.load(true)
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      marks.render_plain_buffer(vim.api.nvim_win_get_buf(win))
    end
    marks.refresh()
  end

  storage.git_branch = function()
    return branch
  end
  storage.get_storage_path = function()
    return basename and basename .. ".json" or default_path()
  end
  storage.reviewed_path = function()
    return basename and basename .. ".reviewed.json"
  end
  -- Leave pre-existing shared and legacy stores untouched.
  storage.legacy_storage_path = function()
    return nil
  end

  local group = vim.api.nvim_create_augroup("ReviewBranch", { clear = true })
  vim.api.nvim_create_autocmd({ "DirChanged", "TabEnter", "FocusGained", "ShellCmdPost", "BufEnter" }, {
    group = group,
    callback = select_branch,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "CodeDiffOpen", "CodeDiffFileSelect", "GitSignsUpdate" },
    callback = vim.schedule_wrap(select_branch),
  })
  select_branch()
  require("review").setup(opts)
end

return M
