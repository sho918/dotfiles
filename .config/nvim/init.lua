vim.g.mapleader = " "
require "options"

local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local repo = "https://github.com/folke/lazy.nvim.git"
  local output = vim.fn.system { "git", "clone", "--filter=blob:none", "--branch=stable", repo, lazypath }
  if vim.v.shell_error ~= 0 then
    error("Could not install lazy.nvim\n" .. output)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins", require "configs.lazy")
require "autocmds"
require "mappings"
require("startup").prepare_dashboard_dir_start()
