#!/bin/bash

STATE="$(nowplaying-cli get playbackRate 2>/dev/null)"
STATE=$(echo "$STATE" | xargs)
TITLE="$(nowplaying-cli get title 2>/dev/null)"
ARTIST="$(nowplaying-cli get artist 2>/dev/null)"

if [ -z "$TITLE" ] || [ "$TITLE" = "null" ]; then
  sketchybar --set $NAME drawing=off
  exit 0
fi

if [ "$STATE" = "1" ]; then
  ICON=􁁒
else
  ICON=􀊄
fi

sketchybar --set $NAME label="$TITLE - $ARTIST" icon="$ICON" drawing=on
