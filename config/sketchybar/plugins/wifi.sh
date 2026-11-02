#!/usr/bin/env bash

source "$CONFIG_DIR/colors.sh"

HELPER="$CONFIG_DIR/helpers/wifi_rssi"
INFO="$($HELPER 2>/dev/null)"

if [ -z "$INFO" ] || [ "$INFO" = "disconnected" ]; then
  ICON="󰤭"
  COLOR=$GREY
else
  RSSI="${INFO#rssi:}"
  if [ "$RSSI" -gt -50 ]; then
    ICON="󰤨"
  elif [ "$RSSI" -gt -60 ]; then
    ICON="󰤥"
  elif [ "$RSSI" -gt -70 ]; then
    ICON="󰤢"
  else
    ICON="󰤟"
  fi
  COLOR=$WHITE
fi

sketchybar --set "$NAME" icon="$ICON" icon.color=$COLOR label.drawing=off

