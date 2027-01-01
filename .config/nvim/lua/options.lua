-- Keep Mason tools available before opening its package manager.
vim.env.PATH = vim.fn.stdpath "data" .. "/mason/bin:" .. vim.env.PATH
for _, provider in ipairs { "node", "python3", "perl", "ruby" } do
  vim.g["loaded_" .. provider .. "_provider"] = 0
end

local opt = vim.opt

-- Display
opt.number = true
opt.relativenumber = false
opt.cursorline = true
opt.cursorlineopt = "number,line"
opt.signcolumn = "yes"
opt.termguicolors = true
opt.list = true
opt.listchars = { tab = "» ", trail = "·", extends = "»", precedes = "«", nbsp = "␣" }
opt.colorcolumn = "120"

-- Search
opt.ignorecase = true
opt.smartcase = true

-- Split
opt.splitright = true
opt.splitbelow = true
opt.splitkeep = "screen"

-- Editing
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.smartindent = true
opt.wrap = false
opt.confirm = true
opt.clipboard:append "unnamedplus"
opt.mouse = "a"

-- Context
opt.scrolloff = 4
opt.sidescrolloff = 8

-- Responsiveness
opt.updatetime = 200
opt.timeoutlen = 400

-- Completion
opt.completeopt = { "menu", "menuone", "noselect" }

-- Substitute
opt.inccommand = "split"

-- UI
opt.laststatus = 3
opt.ruler = false
opt.numberwidth = 2
opt.fillchars:append { eob = " " }
opt.shortmess:append "sI"
opt.whichwrap:append "<>[]hl"
opt.softtabstop = 2
opt.showmode = false
opt.cmdheight = 0

-- Persistent undo
opt.undofile = true
