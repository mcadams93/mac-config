#!/bin/bash

source "$CONFIG_DIR/colors.sh" # Loads all defined colors

apps=$(aerospace list-windows --workspace "$1" | awk -F'|' '{gsub(/^ *| *$/, "", $2); print $2}')
icon_strip=" "
if [ "${apps}" != "" ]; then
  while read -r app; do
    icon_strip+=" $($CONFIG_DIR/plugins/icon_map_fn.sh "$app")"
  done <<<"${apps}"
else
  icon_strip=""
fi

sketchybar --set $NAME label="$icon_strip"

CURRENT=$(aerospace list-workspaces --focused)

if [ "$1" = "$CURRENT" ]; then
  sketchybar --set $NAME background.drawing=on \
                         background.color=$ACCENT_COLOR \
                         background.border_color=$WHITE \
                         background.border_width=2 \
                         background.y_offset=1 \
                         label.color=$ICON_COLOR \
                         icon.color=$LABEL_COLOR
else
  sketchybar --set $NAME background.drawing=on \
                         background.color=$ACCENT_COLOR \
                         background.border_color=$GREY \
                         background.border_width=2 \
                         background.y_offset=1 \
                         label.color=$GREY \
                         icon.color=$GREY
fi

