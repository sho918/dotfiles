-- Inspect a commit without checking it out or replacing a working file.
local function show_commit(picker, item)
  if item and item.commit then
    picker:close()
    vim.cmd.CodeDiff { args = { "history", item.commit .. "^!" } }
  end
end

return {
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      dashboard = {
        enabled = true,
        width = 64,
        preset = {
          header = [[
 Powered By  eovim
]],
          keys = {
            {
              icon = " ",
              key = "f",
              desc = "Find File",
              action = function()
                require("snacks").picker.files { hidden = true }
              end,
            },
            {
              icon = " ",
              key = "g",
              desc = "Find Word",
              action = function()
                require("snacks").picker.grep()
              end,
            },
            {
              icon = " ",
              key = "r",
              desc = "Recent Files",
              action = function()
                require("snacks").picker.recent()
              end,
            },
            {
              icon = " ",
              key = "c",
              desc = "Config",
              action = function()
                require("snacks").picker.files { cwd = vim.fn.stdpath "config" }
              end,
            },
            {
              icon = " ",
              key = "q",
              desc = "Quit",
              action = ":qa",
            },
          },
        },
        sections = {
          { section = "header", padding = 1 },
          {
            icon = " ",
            title = "Recent Projects",
            section = "projects",
            indent = 2,
            limit = 5,
            pick = true,
            session = false,
            padding = 1,
          },
          {
            icon = " ",
            title = "Recent Files",
            section = "recent_files",
            indent = 2,
            limit = 8,
            padding = 1,
          },
          {
            icon = " ",
            title = "Shortcuts",
            section = "keys",
            indent = 2,
            gap = 0,
            padding = 1,
          },
          { section = "startup", padding = 1 },
        },
      },
      bigfile = {
        enabled = true,
        setup = function(ctx)
          local b = vim.b[ctx.buf]
          b.completion = false
          b.minicursorword_disable = true
          b.minihipatterns_disable = true
          vim.wo.foldmethod = "manual"
        end,
      },
      quickfile = { enabled = true },
      explorer = { enabled = true },
      indent = { enabled = true },
      git = { enabled = true },
      picker = {
        enabled = true,
        sources = {
          explorer = {
            hidden = true,
            win = {
              list = {
                keys = {
                  ["<C-h>"] = "explorer_close",
                  ["<C-l>"] = "confirm",
                },
              },
            },
          },
          git_log = { confirm = show_commit },
          git_log_line = { confirm = show_commit },
          git_log_file = { confirm = show_commit },
        },
      },
      input = { enabled = true },
      notifier = { enabled = true },
    },
  },
}
