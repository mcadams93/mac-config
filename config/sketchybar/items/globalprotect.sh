#!/bin/bash

source "$CONFIG_DIR/colors.sh"

sketchybar --add item globalprotect right \
           --set globalprotect \
                 padding_right=0 \
                 icon="󰖟" \
                 icon.font="SF Pro:Regular:16.0" \
                 icon.color=$GREY \
                 label.drawing=off \
                 click_script="$PLUGIN_DIR/globalprotect_toggle.sh" \
           --add item globalprotect.padding right \
           --set globalprotect.padding width=5
