local M = {}
local sessions = require "mini.sessions"
sessions.setup { file = "", autowrite = false }

local function session_name()
  local cwd = vim.fn.getcwd()
  local root = vim.fs.root(cwd, ".git") or cwd
  return vim.fn.sha256(vim.uv.fs_realpath(root) or root) .. ".vim"
end

function M.save()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local buf = vim.api.nvim_win_get_buf(win)
    if
      vim.api.nvim_win_get_config(win).relative == ""
      and (vim.bo[buf].buftype ~= "" or vim.api.nvim_buf_get_name(buf) == "")
    then
      return vim.notify("Close temporary windows before saving a session", vim.log.levels.WARN)
    end
  end

  local previous = vim.o.sessionoptions
  vim.o.sessionoptions = "buffers,curdir,folds,tabpages,winsize"
  local ok, err = pcall(sessions.write, session_name())
  vim.o.sessionoptions = previous
  if not ok then
    vim.notify(err, vim.log.levels.ERROR)
  end
end

function M.load()
  local name = session_name()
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
