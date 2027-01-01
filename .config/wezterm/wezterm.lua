local wezterm = require("wezterm")
local smart_splits = wezterm.plugin.require("https://github.com/smart-splits-nvim/backend-wezterm")
local balance = require("balance")

-- Copy the last completed command using OSC 133 semantic zones.
-- https://wezterm.org/config/lua/pane/get_semantic_zones.html
local function copy_last_command(include_input)
  return function(window, pane)
    local zones = pane:get_semantic_zones()
    for prompt_index = #zones, 1, -1 do
      if zones[prompt_index].semantic_type == "Prompt" then
        local inputs = {}
        local last_input_index
        for input_index = prompt_index - 1, 1, -1 do
          local input = zones[input_index]
          if input.semantic_type == "Prompt" then
            break
          end
          if input.semantic_type == "Input" then
            last_input_index = last_input_index or input_index
            table.insert(inputs, 1, input)
          end
        end
        if last_input_index then
          local parts = {}
          if include_input then
            local last_y = -math.huge
            for _, input in ipairs(inputs) do
              local start_x, start_y = input.start_x, input.start_y
              -- fish marks the right prompt as Input too; skip the rest of that row.
              if start_y <= last_y then
                start_x, start_y = 0, last_y + 1
              end
              if start_y <= input.end_y then
                table.insert(parts, pane:get_text_from_region(start_x, start_y, input.end_x, input.end_y))
                last_y = input.end_y
              end
            end
          end
          local first = zones[last_input_index + 1]
          if first.semantic_type == "Output" then
            local last = zones[prompt_index - 1]
            table.insert(parts, pane:get_text_from_region(first.start_x, first.start_y, last.end_x, last.end_y))
          end
          window:copy_to_clipboard(table.concat(parts, "\n"), "Clipboard")
          return
        end
        break
      end
    end
    window:toast_notification(
      "WezTerm",
      "No command region available to copy. Check shell integration and scrollback.",
      nil,
      4000
    )
  end
end

local config = wezterm.config_builder()

-- general
-- https://wezterm.org/config/lua/config/automatically_reload_config.html
-- https://wezterm.org/config/lua/config/use_ime.html
-- https://wezterm.org/config/lua/config/scrollback_lines.html
config.automatically_reload_config = true
config.use_ime = true
config.scrollback_lines = 5000

-- font
-- https://wezterm.org/config/lua/config/font.html
-- https://wezterm.org/config/lua/config/font_size.html
-- https://wezterm.org/config/lua/config/color_scheme.html
-- https://wezterm.org/config/lua/config/harfbuzz_features.html
config.font = wezterm.font("UDEV Gothic 35NF")
config.font_size = 14.0
config.color_scheme = "Catppuccin Mocha"
config.harfbuzz_features = { "calt=0", "clig=0", "liga=0" }

-- window
-- https://wezterm.org/config/lua/config/enable_tab_bar.html
-- https://wezterm.org/config/lua/config/hide_tab_bar_if_only_one_tab.html
-- https://wezterm.org/config/lua/config/window_decorations.html
-- https://wezterm.org/config/lua/config/window_padding.html
-- https://wezterm.org/config/lua/config/window_background_opacity.html
-- https://wezterm.org/config/lua/config/macos_window_background_blur.html
config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = true
config.window_decorations = "RESIZE"
config.window_padding = { left = 0, right = 0, top = 0, bottom = 0 }
config.window_background_opacity = 0.8
config.macos_window_background_blur = 5

-- quick select
-- https://wezterm.org/config/lua/config/quick_select_patterns.html
config.quick_select_patterns = {
  "[0-9a-zA-Z]+[._-][0-9a-zA-Z._-]+",
}

-- hyperlinks
-- https://wezterm.org/config/lua/config/hyperlink_rules.html
config.hyperlink_rules = {
  {
    regex = [[\bhttps://[\w.-]+\.[a-zA-Z]{2,15}\S*\b]],
    format = "$0",
  },
  {
    regex = [[\bhttps?://(?:localhost|127\.0\.0\.1)(?::\d{1,5})?\S*\b]],
    format = "$0",
  },
  {
    regex = [[\bhttps://(?:[\d]{1,3}\.){3}[\d]{1,3}\S*\b]],
    format = "$0",
  },
}

-- keymap
-- https://wezterm.org/config/lua/config/leader.html
-- https://wezterm.org/config/lua/config/keys.html
config.leader = { key = "a", mods = "CTRL", timeout_milliseconds = 1500 }
config.keys = {
  {
    mods = "LEADER",
    key = "-",
    action = wezterm.action.SplitVertical({ domain = "CurrentPaneDomain" }),
  },
  {
    mods = "LEADER",
    key = "\\",
    action = wezterm.action.SplitHorizontal({ domain = "CurrentPaneDomain" }),
  },
  {
    mods = "LEADER",
    key = "z",
    action = wezterm.action.TogglePaneZoomState,
  },
  {
    mods = "LEADER",
    key = "f",
    action = wezterm.action.QuickSelect,
  },
  {
    mods = "LEADER",
    key = "w",
    action = wezterm.action.ShowLauncherArgs({ flags = "WORKSPACES", title = "Select workspace" }),
  },
  {
    mods = "LEADER",
    key = ",",
    action = wezterm.action.PromptInputLine({
      description = "(wezterm) Set workspace title:",
      action = wezterm.action_callback(function(win, pane, line)
        if line then
          wezterm.mux.rename_workspace(wezterm.mux.get_active_workspace(), line)
        end
      end),
    }),
  },
  {
    mods = "LEADER",
    key = "Space",
    action = wezterm.action.PaneSelect({
      mode = "SwapWithActive",
    }),
  },
  {
    mods = "LEADER",
    key = "Enter",
    action = wezterm.action.ActivateCopyMode,
  },
  {
    mods = "LEADER",
    key = "y",
    action = wezterm.action_callback(copy_last_command(false)),
  },
  {
    mods = "LEADER|SHIFT",
    key = "Y",
    action = wezterm.action_callback(copy_last_command(true)),
  },
  -- for Claude Code
  {
    key = "Enter",
    mods = "SHIFT",
    action = wezterm.action.SendString("\n"),
  },
  -- Balance panes horizontally (left/right)
  {
    mods = "LEADER",
    key = "=",
    action = wezterm.action_callback(balance.balance_panes("x")),
  },
  -- Balance panes vertically (up/down)
  {
    mods = "LEADER",
    key = "+",
    action = wezterm.action_callback(balance.balance_panes("y")),
  },
  -- Leader + a + a  -> ctrl+a
  {
    key = "a",
    mods = "LEADER",
    action = wezterm.action.SendKey({ key = "a", mods = "CTRL" }),
  },
}

smart_splits.apply_to_config(config, { block_nav_on_zoom = true })
return config
