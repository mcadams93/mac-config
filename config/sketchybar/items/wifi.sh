#!/bin/bash

sketchybar --add item wifi right \
           --set wifi script="$PLUGIN_DIR/wifi.sh" \
                      icon="󰤨" \
                      icon.font="Hack Nerd Font:Regular:16.0" \
                      label.drawing=off \
                      update_freq=5 \
           --subscribe wifi wifi_change

