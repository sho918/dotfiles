return {
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            runtime = { version = "LuaJIT" },
            workspace = {
              library = { vim.env.VIMRUNTIME .. "/lua", vim.fn.stdpath "data" .. "/lazy/lazy.nvim/lua/lazy" },
            },
          },
        },
      })
      vim.diagnostic.config {
        jump = {
          on_jump = function(_, bufnr)
            vim.diagnostic.open_float { bufnr = bufnr, scope = "cursor", focus = false }
          end,
        },
      }

      local servers = {
        "lua_ls",
        "pyright",
        "vtsls",
        "eslint",
        "jsonls",
        "html",
        "cssls",
      }
      vim.lsp.enable(servers)
    end,
  },
}
