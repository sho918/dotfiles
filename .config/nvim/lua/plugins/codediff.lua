return {
  {
    "esmuellert/codediff.nvim",
    version = "^4.0.0",
    cmd = "CodeDiff",
    opts = {
      diff = { cycle_hunks_across_files = true },
      keymaps = {
        view = {
          quit = { "q", "<leader>gq" },
          toggle_explorer = { "<leader>b", "<leader>gt" },
        },
      },
    },
  },
}
