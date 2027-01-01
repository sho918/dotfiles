local terminal = "com.superlogical.terminal"

rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("ctrl+a>\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>z", "pane.zoom")
rex.bind("ctrl+a>w", "session.switch")
rex.bind("ctrl+a>,", "session.rename")
rex.bind("ctrl+a>enter", "pane.copy_mode.enter")
rex.bind("ctrl+a>a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>=", "pane.balance")
rex.bind("ctrl+a>shift+=", "pane.balance")
rex.bind("ctrl+a>tab", "pane.focus_next")
rex.bind("shift+enter", function()
  assert(rex.block.call(terminal, "write", { data = "\n" }))
  return true
end)

-- Leave Ctrl+H/J/K/L to Neovim.
rex.bind("ctrl+a>r", "client.mode.enter", { name = "resize" })
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+a>" .. key, "pane.focus", { direction = direction, wrap = false })
  rex.bind("resize/" .. key, "pane.resize", { direction = direction })
end
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/esc", "client.mode.exit")

local function active_window()
  local view = assert(rex.session.view({}))
  for _, window in ipairs(view.windows) do
    if window.window_id == view.active_window_id then
      return window
    end
  end
  error("No active window")
end

local function pick(title, items)
  assert(#items > 0, "No matches for " .. title)
  local value, reason, detail = rex.ui.pick({ title = title, items = items })
  if not value and reason ~= "cancelled" then
    error(detail or reason)
  end
  return value
end

rex.action({
  name = "swap_pane",
  title = "Swap Pane",
  run = function(ctx)
    local items = {}
    for _, layer in ipairs(active_window().layers) do
      if layer.state ~= "minimized" then
        for _, block in ipairs(layer.blocks) do
          if block.block_id ~= ctx.block_id then
            local title = rex.block.call(terminal, "title", { block_id = block.block_id })
            table.insert(items, {
              id = block.block_id,
              title = title and title.title or block.label,
              detail = block.block_id:sub(-8),
            })
          end
        end
      end
    end
    local other = pick("Swap Pane", items)
    if other then
      assert(rex.session.swap_blocks({ block_id = ctx.block_id, other_block_id = other }))
    end
  end,
})
rex.bind("ctrl+a>space", "swap_pane")

local function floating(key, name, command)
  rex.action({
    name = name,
    title = "Toggle Floating " .. command,
    run = function(ctx)
      for _, layer in ipairs(active_window().layers) do
        if layer.kind == "floating" then
          for _, block in ipairs(layer.blocks) do
            if block.label == name then
              local hide = block.block_id == ctx.block_id
              assert(rex.session.set_layer_state({
                layer_id = layer.layer_id,
                state = hide and "minimized" or "normal",
                focus = not hide,
              }))
              return
            end
          end
        end
      end
      local process = assert(rex.block.call(terminal, "process", {}))
      local cwd = (process.foreground or process.child).cwd
      local layout = rex.layout.block({
        flavor = terminal .. ".shell",
        options = { cwd = assert(cwd), command = { command } },
      })
      layout.block.label = name
      assert(rex.session.new_layer({ bounds = { 0.08, 0.08, 0.84, 0.84 }, layout = layout, focus = true }))
    end,
  })
  rex.bind("ctrl+a>" .. key, name)
end

floating("t", "floating_fish", "fish")
floating("shift+g", "floating_lazygit", "lazygit")

local function exec(argv, options)
  local result = assert(rex.exec(argv, options))
  assert(result.ok, result.stderr)
  return result.stdout
end

rex.action({
  name = "repository_picker",
  title = "Switch Repository",
  run = function()
    local items = {}
    for path in exec({ "ghq", "list", "--full-path" }):gmatch("[^\n]+") do
      table.insert(items, { id = path, title = path:match("[^/]+$"), subtitle = path, icon = "folder" })
    end
    local path = pick("Switch Repository", items)
    if not path then
      return
    end

    -- A stable host/owner/repo label survives changing directories inside the session.
    local label = path:match("[^/]+/[^/]+/[^/]+$") or path
    for _, session in ipairs(assert(rex.call("session.list")).sessions) do
      if session.label == label then
        rex.client.queue("session.select", { session_id = session.session_id })
        return
      end
    end
    local layout = rex.layout.block({ flavor = terminal .. ".shell", options = { cwd = path } })
    local session = assert(rex.call("session.create", { label = label, initial_windows = { { layout = layout } } }))
    rex.client.queue("session.select", { session_id = session.session_id })
  end,
})
rex.bind("ctrl+a>g", "repository_picker")

require("selection").setup(pick, exec)

-- Apply locally from the command palette without enabling Remote Control.
rex.action({
  name = "apply_dotfiles_appearance",
  title = "Apply Dotfiles Appearance",
  run = function()
    local dir = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
    local function setting(name, value)
      rex.client.queue("client.setting." .. name, { value = value })
    end
    setting("interface.appearance.scheme", "dark")
    rex.client.queue("client.theme.import", { path = dir .. "/rex/themes/Catppuccin Mocha.conf" })
    setting("terminal.typography.font", "UDEV Gothic 35NF")
    setting("terminal.typography.size", 14)
    setting("terminal.advanced_fonts.ligatures", false)
    setting("interface.pane_padding.horizontal", 12)
    setting("interface.pane_padding.vertical", 8)
    setting("interface.toolbar.auto_hide_toolbar", "on_hover")
  end,
})
