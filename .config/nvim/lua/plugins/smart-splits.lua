local backend
local block = vim.env.REX_BLOCK
if block and block ~= "" and vim.fn.executable "rex" == 1 then
  backend = {
    name = "Rex",
    protocol_version = "3.0.0",
    detect = function()
      return true
    end,
    move = function(direction)
      local result = vim.system({ "rex", "--autostart=false", "focus", "-s", block, direction }):wait(500)
      return result.code == 0
    end,
  }
end

return {
  {
    "smart-splits-nvim/smart-splits.nvim",
    version = "^3.0.0",
    event = "VeryLazy",
    opts = {
      ignored_buftypes = { "nofile", "quickfix", "prompt" },
      ignored_filetypes = { "snacks_picker_list" },
      resize = { amount = 3 },
      mux = { backend = backend },
      log = { level = "info" },
    },
  },
}
