#!/bin/bash

source "$CONFIG_DIR/colors.sh"

osascript -e '
    tell application "System Events" to tell process "GlobalProtect"
        click menu bar item 1 of menu bar 2
        set frontmost to true
        tell window 1
            if exists (first UI element whose title is "Connect") then
                tell (first UI element whose title is "Connect") to if exists then click
            else
                tell (first UI element whose title is "Disconnect") to if exists then click
            end if
        end tell
        click menu bar item 1 of menu bar 2
    end tell
'

# Toggle colors based on current state
CURRENT_COLOR=$(sketchybar --query globalprotect | grep -o '"color":0x[a-f0-9]*' | head -1)

if echo "$CURRENT_COLOR" | grep -q "$GREY"; then
    sketchybar --set globalprotect icon.color=$WHITE
else
    sketchybar --set globalprotect icon.color=$GREY
fi
