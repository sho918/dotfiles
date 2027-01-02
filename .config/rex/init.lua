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
rex.bind("ctrl+a>[", "client.navigate.back")
rex.bind("ctrl+a>]", "client.navigate.forward")
rex.bind("ctrl+a>p", "pane.go_to")
rex.bind("ctrl+a>s", "pane.view_activity")
rex.bind("ctrl+a>u", "session.undo_close")
rex.bind("ctrl+a>c", "client.tab.new")
rex.bind("ctrl+a>n", "session.next")
rex.bind("ctrl+a>shift+n", "session.previous")
rex.bind("ctrl+a>m", "client.tab.unread")
rex.bind("ctrl+a>o", "session.collapse_others")

-- The Review Block runs outside the login shell and may lack Homebrew's PATH.
local dffy = "dffy"
for _, path in ipairs({ "/opt/homebrew/bin/dffy", "/usr/local/bin/dffy" }) do
  if rex.fs.stat(path) then
    dffy = path
    break
  end
end
require("plugins.dffy.init").setup({
  bin = dffy,
  review = { command = "pr", title = "Pull Requests" },
})
rex.bind("ctrl+a>v", "dffy_toggle")
rex.bind("ctrl+a>shift+v", "dffy_review")
if rex.plugin then
  rex.bind("ctrl+a>shift+r", "dffy_block")
end

local function focus_adjacent_pane(direction)
  -- Neovim's smart-splits handles internal splits before moving to Rex.
  local process = rex.block.call(terminal, "process", {})
  if process and process.foreground and process.foreground.name == "nvim" then
    return false
  end

  -- Preserve application shortcuts when there is no adjacent pane.
  local view = rex.session.view({})
  local result = view and rex.session.focus_direction({ direction = direction, wrap = false })
  return result ~= nil and result.revision ~= view.revision
end

rex.bind("ctrl+a>r", "client.mode.enter", { name = "resize" })
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, function()
    return focus_adjacent_pane(direction)
  end)
  rex.bind("ctrl+a>" .. key, "pane.focus", { direction = direction, wrap = false })
  rex.bind("ctrl+a>ctrl+" .. key, "pane.send_key", { key = "ctrl+" .. key })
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

local function pick(title, items, options)
  local prompt = options or {}
  assert(#items > 0 or prompt.allow_other, "No matches for " .. title)
  -- Rex rejects the entire prompt above 2,000 rows.
  if #items > 2000 then
    title = title .. " (first 2,000 of " .. #items .. ")"
    for i = #items, 2001, -1 do
      items[i] = nil
    end
  end
  prompt.title, prompt.items = title, items
  local value, reason, detail = rex.ui.pick(prompt)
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

rex.action({
  name = "floating_fish",
  title = "Toggle Floating fish",
  run = function(ctx)
    for _, layer in ipairs(active_window().layers) do
      if layer.kind == "floating" then
        for _, block in ipairs(layer.blocks) do
          if block.label == "floating_fish" then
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
      options = { cwd = assert(cwd), command = { "fish" } },
    })
    layout.block.label = "floating_fish"
    assert(rex.session.new_layer({ bounds = { 0.08, 0.08, 0.84, 0.84 }, layout = layout, focus = true }))
  end,
})
rex.bind("ctrl+a>t", "floating_fish")

local function exec(argv, options)
  local result = assert(rex.exec(argv, options))
  assert(result.ok, result.stderr)
  return result.stdout
end

require("projects").setup(pick, exec)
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

rex.action({
  name = "apply_dotfiles_workflow",
  title = "Apply Dotfiles Workflow",
  run = function()
    rex.client.queue("client.setting.terminal.keyboard.option", { value = "sends_alt" })
    rex.client.queue("client.setting.terminal.keyboard.sequence_hints", { value = true })
    rex.client.queue("client.setting.interface.undo_close.confirm", { value = "automatic" })
    rex.client.queue("client.sidebar.activity.by_priority")

    local activity = "client.setting.notifications.activity."
    rex.client.queue(activity .. "tab_activity", { value = true })
    rex.client.queue(activity .. "idle_in_activity", { value = false })
    rex.client.queue(activity .. "system_notifications", { value = true })
    rex.client.queue(activity .. "sounds", { value = false })
    for _, status in ipairs({ "working", "blocked", "error", "done" }) do
      rex.client.queue(activity .. "status_" .. status, {
        value = true,
        tabs = true,
        notifications = status == "blocked" or status == "error",
        sound = false,
      })
    end
  end,
})
