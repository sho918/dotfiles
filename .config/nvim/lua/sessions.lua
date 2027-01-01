local M = {}
local sessions = require "mini.sessions"
sessions.setup { file = "", autowrite = false }

local function project_root()
  local cwd = vim.fn.getcwd()
  local root = vim.fs.root(cwd, ".git") or cwd
  return vim.uv.fs_realpath(root) or root
end

local function session_name(root)
  -- Earlier sessions could include files from unrelated projects.
  return "project-" .. vim.fn.sha256(root) .. ".vim"
end

local function in_project(root, file)
  local path = vim.uv.fs_realpath(file) or vim.fs.normalize(vim.fn.resolve(vim.fn.fnamemodify(file, ":p")))
  if not vim.fs.relpath(root, path) then
    return false
  end
  local repo = vim.fs.root(path, ".git")
  return not repo or repo == root
end

local function local_args(root, win)
  for _, file in ipairs(vim.fn.argv(-1, win)) do
    if not in_project(root, file) then
      return false
    end
  end
  return true
end

function M.save()
  local root = project_root()
  local mixed = "Close windows and remove arguments from other projects before saving a session"
  if not local_args(root, -1) then
    return vim.notify(mixed, vim.log.levels.WARN)
  end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_config(win).relative == "" then
      local buf = vim.api.nvim_win_get_buf(win)
      local file = vim.api.nvim_buf_get_name(buf)
      if vim.bo[buf].buftype ~= "" or file == "" then
        return vim.notify("Close temporary windows before saving a session", vim.log.levels.WARN)
      end
      if not in_project(root, file) or not local_args(root, win) then
        return vim.notify(mixed, vim.log.levels.WARN)
      end
    end
  end

  -- :mksession includes listed buffers, even a window's hidden alternate file.
  -- Unlist them only during the write, without firing BufDelete or BufAdd.
  local excluded = {}
  for _, buf in ipairs(vim.fn.getbufinfo { buflisted = 1 }) do
    if buf.name == "" or vim.bo[buf.bufnr].buftype ~= "" or not in_project(root, buf.name) then
      table.insert(excluded, buf.bufnr)
    end
  end

  local previous, events = vim.o.sessionoptions, vim.o.eventignore
  local ok, err = pcall(function()
    vim.o.eventignore = "all"
    for _, buf in ipairs(excluded) do
      vim.bo[buf].buflisted = false
    end
    vim.o.sessionoptions = "buffers,curdir,folds,tabpages,winsize"
    sessions.write(session_name(root))
  end)
  for _, buf in ipairs(excluded) do
    if vim.api.nvim_buf_is_valid(buf) then
      vim.bo[buf].buflisted = true
    end
  end
  vim.o.eventignore = events
  vim.o.sessionoptions = previous
  if not ok then
    vim.notify(err, vim.log.levels.ERROR)
  end
end

function M.load()
  local name = session_name(project_root())
  if vim.fn.filereadable(vim.fs.joinpath(sessions.config.directory, name)) == 0 then
    return vim.notify("No saved session for this project", vim.log.levels.INFO)
  end

  -- mini.sessions wipes all buffers on restore, including unlisted ones.
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].modified or vim.bo[buf].buftype == "terminal" then
      return vim.notify("Save edits and close terminals before restoring a session", vim.log.levels.WARN)
    end
  end
  sessions.read(name)
end

return M
