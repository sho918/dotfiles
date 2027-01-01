return {
  {
    "kevinhwang91/nvim-ufo",
    event = "User FirstFile",
    dependencies = { "kevinhwang91/promise-async" },
    init = function()
      vim.o.foldcolumn = "0"
      vim.o.foldlevel = 99
      vim.o.foldlevelstart = 99
      vim.o.foldenable = true
    end,
    opts = {
      provider_selector = function(_, ft)
        if ft == "bigfile" then
          return ""
        end
        return { "treesitter", "indent" }
      end,
    },
  },
}
