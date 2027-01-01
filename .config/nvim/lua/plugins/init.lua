return {
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1100,
    opts = {
      style = "night",
      on_highlights = function(hl)
        hl.CursorLine = { bg = "#2a2a3a" }
        hl.CursorLineNr = { fg = "#fab387", bold = true }
      end,
    },
    config = function(_, opts)
      require("tokyonight").setup(opts)
      vim.cmd.colorscheme "tokyonight"
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    event = { "User FirstFile", "TermOpen" },
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = { globalstatus = true, disabled_filetypes = { statusline = { "snacks_dashboard" } } },
      sections = {
        lualine_c = { { "filename", path = 1 } },
        lualine_x = {
          function()
            if vim.bo.filetype == "python" and package.loaded["venv-selector"] then
              return require("venv-selector.statusline.lualine").render()
            end
            return ""
          end,
          "lsp_status",
          "filetype",
        },
      },
    },
  },
  { "folke/which-key.nvim", event = "VeryLazy", cmd = "WhichKey", opts = {} },
  {
    "mason-org/mason.nvim",
    cmd = { "Mason", "MasonInstall", "MasonUninstall", "MasonUpdate", "MasonLog" },
    opts = { PATH = "skip" },
  },
}
