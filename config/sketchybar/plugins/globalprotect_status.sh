#!/bin/bash

source "$CONFIG_DIR/colors.sh"

# Check if GlobalProtect VPN is connected
if ifconfig 2>/dev/null | grep -A1 'utun.*<UP,POINTOPOINT' | grep -q 'inet '; then
  COLOR=$WHITE
else
  COLOR=$GREY
fi

sketchybar --set "$NAME" icon.color="$COLOR"
