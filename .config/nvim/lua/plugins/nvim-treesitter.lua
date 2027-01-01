local parsers = {
  "lua",
  "vim",
  "vimdoc",
  "python",
  "javascript",
  "typescript",
  "tsx",
  "json",
  "html",
  "css",
  "markdown",
  "markdown_inline",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = function()
      local ts = require "nvim-treesitter"
      ts.update():wait(300000)
      ts.install(parsers):wait(300000)
    end,
    config = function()
      vim.api.nvim_create_user_command("TSInstallAll", function()
        require("nvim-treesitter").install(parsers)
      end, { desc = "Install configured Tree-sitter parsers" })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    main = "nvim-treesitter-textobjects",
    opts = { select = { lookahead = true } },
  },
  { "windwp/nvim-ts-autotag", event = "InsertEnter", opts = {} },
  { "JoosepAlviste/nvim-ts-context-commentstring", event = { "BufReadPre", "BufNewFile" }, opts = {} },
}
