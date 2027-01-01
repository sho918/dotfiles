return {
  {
    "nvim-mini/mini.nvim",
    event = { "BufReadPre", "BufNewFile" },
    keys = {
      {
        "<leader>ft",
        function()
          require("snacks").picker.grep {
            search = [[\b(TODO|FIX(ME|IT)?|BUG|ISSUE|HACK|WARN(ING)?|XXX|TEST|PERF|NOTE|INFO):]],
            live = false,
          }
        end,
        desc = "Find TODO Comments",
      },
    },
    config = function()
      require("mini.tabline").setup()
      require("mini.align").setup {
        mappings = { start = "<leader>a", start_with_preview = "<leader>A" },
      }
      require("mini.cursorword").setup()
      require("mini.move").setup {
        mappings = {
          line_left = "",
        },
      }
      require("mini.splitjoin").setup()
      local extra = require "mini.extra"
      extra.setup()
      local words = extra.gen_highlighter.words
      require("mini.hipatterns").setup {
        highlighters = {
          fixme = words({ "FIX", "FIXME", "BUG", "FIXIT", "ISSUE" }, "MiniHipatternsFixme"),
          hack = words({ "HACK", "WARN", "WARNING", "XXX" }, "MiniHipatternsHack"),
          todo = words({ "TODO", "TEST", "PERF" }, "MiniHipatternsTodo"),
          note = words({ "NOTE", "INFO" }, "MiniHipatternsNote"),
        },
      }
      require("mini.visits").setup()

      -- Use one window-local match for both ASCII and full-width whitespace.
      local group = vim.api.nvim_create_augroup("TrailingWhitespace", { clear = true })
      local function clear()
        for _, match in ipairs(vim.fn.getmatches()) do
          if match.group == "MiniTrailspace" then
            vim.fn.matchdelete(match.id)
          end
        end
      end
      local function highlight()
        clear()
        if vim.fn.mode() == "n" and vim.bo.buftype == "" and vim.bo.filetype ~= "bigfile" then
          vim.fn.matchadd("MiniTrailspace", [[\%(\s\|\%u3000\)\+$]])
        end
      end
      local function colors()
        vim.api.nvim_set_hl(0, "MiniTrailspace", { default = true, link = "Error" })
      end
      colors()
      vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = colors })
      vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter", "InsertLeave" }, { group = group, callback = highlight })
      vim.api.nvim_create_autocmd({ "WinLeave", "BufLeave", "InsertEnter" }, { group = group, callback = clear })
    end,
  },
}
