-- Keep Git queries and secondary UI off the first redraw, including directory starts.
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  group = vim.api.nvim_create_augroup("FirstFile", { clear = true }),
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" or args.file == "" then
      return
    end
    vim.api.nvim_clear_autocmds { group = args.group }
    vim.schedule(function()
      vim.api.nvim_exec_autocmds("User", { pattern = "FirstFile", modeline = false })
    end)
  end,
})

-- Snacks skips detection when the previous filetype is still bigfile on :edit.
vim.api.nvim_create_autocmd("BufReadPre", {
  callback = function(args)
    if vim.bo[args.buf].filetype == "bigfile" then
      vim.bo[args.buf].filetype = ""
      local b = vim.b[args.buf]
      b.completion = nil
      b.minicursorword_disable = nil
      b.minihipatterns_disable = nil
    end
  end,
})

local treesitter_group = vim.api.nvim_create_augroup("Treesitter", { clear = true })
vim.api.nvim_create_autocmd("FileType", {
  pattern = "*",
  group = treesitter_group,
  callback = function(args)
    if args.match == "bigfile" then
      return
    end
    local has_parser, parser = pcall(vim.treesitter.get_parser, args.buf)
    if not has_parser or not parser then
      return
    end

    pcall(vim.treesitter.start, args.buf)
    local has_query, query = pcall(vim.treesitter.query.get, parser:lang(), "indents")
    if has_query and query then
      vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

local yank_group = vim.api.nvim_create_augroup("HighlightYank", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
  group = yank_group,
  callback = function()
    vim.hl.on_yank { higroup = "IncSearch", timeout = 200 }
  end,
})

local save_group = vim.api.nvim_create_augroup("NotifySave", { clear = true })
vim.api.nvim_create_autocmd("BufWritePost", {
  group = save_group,
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" then
      return
    end
    local name = vim.api.nvim_buf_get_name(args.buf)
    if name == "" then
      return
    end
    local display = vim.fn.fnamemodify(name, ":~:.")
    vim.notify(("Saved %s"):format(display), vim.log.levels.INFO, { title = "Write" })
  end,
})
