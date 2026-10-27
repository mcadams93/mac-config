#!/bin/bash

source "$CONFIG_DIR/colors.sh"

# Toggle GlobalProtect VPN via AppleScript
osascript -e '
tell application "System Events" to tell process "GlobalProtect"
    click menu bar item 1 of menu bar 2
    delay 0.5
    tell menu bar item 1 of menu bar 2
        if exists (menu item "Connect" of menu 1) then
            click menu item "Connect" of menu 1
        else if exists (menu item "Disconnect" of menu 1) then
            click menu item "Disconnect" of menu 1
        end if
    end tell
end tell
'

# Wait for GP to settle, then update color based on actual state
sleep 2
source "$CONFIG_DIR/colors.sh"

if ifconfig 2>/dev/null | grep -A1 'utun.*<UP,POINTOPOINT' | grep -q 'inet '; then
  COLOR=$WHITE
else
  COLOR=$GREY
fi

sketchybar --set "$NAME" icon.color="$COLOR"
