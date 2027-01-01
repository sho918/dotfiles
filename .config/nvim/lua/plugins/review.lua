return {
  {
    "georgeguimaraes/review.nvim",
    version = "1.14.1",
    -- Restore inline notes after the initial redraw or on the first review command.
    event = "User FirstFile",
    cmd = "Review",
    dependencies = { "esmuellert/codediff.nvim", "MunifTanjim/nui.nvim" },
    config = function(_, opts)
      require("configs.review").setup(opts)
    end,
    opts = {
      keymaps = { send_sidekick = false },
      export = {
        header = "## Review notes",
        clear_on_close = false,
      },
    },
  },
  {
    "BSchrift/critique.nvim",
    version = "^0.12.1",
    cmd = "Critique",
    opts = { footer = false },
  },
}
