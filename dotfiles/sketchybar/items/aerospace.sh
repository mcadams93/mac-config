#!/usr/bin/env bash

sketchybar --add event aerospace_workspace_change
for sid in $(aerospace list-workspaces --all); do
    apps=$(aerospace list-windows --workspace "$sid" | awk -F'|' '{gsub(/^ *| *$/, "", $2); print $2}')
    
    icon_strip=" "
    if [ "${apps}" != "" ]; then
      while read -r app; do
        icon_strip+=" $($CONFIG_DIR/plugins/icon_map_fn.sh "$app")"
      done <<<"${apps}"
    else
      icon_strip=""
    fi

    sketchybar --add item space."$sid" left \
        --subscribe space."$sid" aerospace_workspace_change space_windows_change \
        --set space."$sid" \
        background.color=0x44ffffff \
        background.corner_radius=5 \
        background.height=30 \
        background.drawing=off \
        label.font.size=14.0 \
        label="$icon_strip" \
        label.drawing=on \
        label.font="sketchybar-app-font:Regular:16.0" \
        label.padding_right=15 \
        icon="$sid" \
        icon.font="sketchybar-app-font:Regular:16.0" \
        icon.padding_left=5 \
        icon.padding_right=0 \
        click_script="aerospace workspace $sid" \
        script="~/.config/sketchybar/plugins/aerospacer.sh $sid"
done

