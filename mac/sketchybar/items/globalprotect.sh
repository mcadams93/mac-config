#!/bin/bash

source "$CONFIG_DIR/colors.sh"

sketchybar --add item globalprotect right \
           --set globalprotect \
                 icon=󰖟 \
                 icon.font="SF Pro:Regular:16.0" \
                 label.drawing=off \
                 padding_right=0 \
                 script="$PLUGIN_DIR/globalprotect_status.sh" \
                 update_freq=10 \
                 click_script="$PLUGIN_DIR/globalprotect_toggle.sh" \
           --subscribe globalprotect system_woke \
           --add item globalprotect.padding right \
           --set globalprotect.padding \
                 width=5
