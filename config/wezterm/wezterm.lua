local wezterm = require "wezterm"
local config = wezterm.config_builder()
local action = wezterm.action

config.adjust_window_size_when_changing_font_size = false
config.font = wezterm.font {
  family = 'JetBrains Mono',
  weight = 'Medium',
  harfbuzz_features = { 'calt=0', 'clig=0', 'liga=0' }, -- disable ligatures
}
config.font_size = 16.0
config.line_height = 1.0
config.color_scheme = "Catppuccin Macchiato"

config.window_padding = { left = '0.5cell', right = '0.5cell', top = '0.5cell', bottom = '0.5cell' }
config.default_cursor_style = 'BlinkingBar'

config.window_decorations = 'RESIZE'
config.window_background_opacity = 0.9
config.macos_window_background_blur = 30

config.term = "xterm-256color"
config.front_end = "WebGpu"

-- https://github.com/wez/wezterm/issues/3299#issuecomment-2145712082
wezterm.on("gui-startup", function(cmd)
  local active = wezterm.gui.screens().active
    local tab, pane, window = wezterm.mux.spawn_window(cmd or {})
  window:guiwindow():setposition(active.x, active.y)
  window:guiwindow():set_innersize(active.width, active.height)
end)

config.keys = {
  { key = 'LeftArrow', mods = 'OPT', action = action.SendKey { key = 'b', mods = 'ALT'} },
  { key = 'RightArrow', mods = 'OPT', action = action.SendKey { key = 'f', mods = 'ALT' } },
}

return config
