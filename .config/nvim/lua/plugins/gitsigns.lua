return {
  {
    "lewis6991/gitsigns.nvim",
    event = "User FirstFile",
    opts = {
      on_attach = function(buf)
        return vim.bo[buf].filetype ~= "bigfile"
      end,
      current_line_blame = true,
      current_line_blame_opts = {
        delay = 200,
      },
      preview_config = {
        border = "rounded",
        relative = "cursor",
        row = 1,
        col = 1,
      },
      signs = {
        add = { text = "+" },
        change = { text = "~" },
        delete = { text = "_" },
        topdelete = { text = "^" },
        changedelete = { text = "~" },
      },
    },
  },
}
