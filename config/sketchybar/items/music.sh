#!/bin/bash

sketchybar --add item music e \
           --set music label.color=$LABEL_COLOR \
                       label.max_chars=30 \
                       scroll_texts=on \
                       icon.padding_left=0 \
                       icon=􀑪             \
                       icon.color=$ICON_COLOR   \
                       background.drawing=off \
                       update_freq=5 \
                       script="$PLUGIN_DIR/music.sh"
