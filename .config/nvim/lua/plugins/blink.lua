return {
  {
    "saghen/blink.cmp",
    version = "1.*",
    event = { "InsertEnter", "CmdlineEnter" },
    dependencies = {
      {
        "L3MON4D3/LuaSnip",
        dependencies = { "rafamadriz/friendly-snippets" },
        config = function()
          require("luasnip").setup { history = true, updateevents = "TextChanged,TextChangedI" }
          require("luasnip.loaders.from_vscode").lazy_load()
        end,
      },
    },
    opts = {
      sources = { default = { "lsp", "snippets", "buffer", "path" } },
      snippets = { preset = "luasnip" },
      keymap = {
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = { "select_and_accept", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      },
      completion = { documentation = { auto_show = true, auto_show_delay_ms = 200 } },
      cmdline = {
        enabled = true,
        keymap = {
          preset = "cmdline",
          ["<Tab>"] = { "show", "accept" },
        },
        completion = { menu = { auto_show = true } },
      },
      fuzzy = { implementation = "lua" },
    },
  },
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = { fast_wrap = {} } },
}
