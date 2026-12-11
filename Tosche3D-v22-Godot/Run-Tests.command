#!/bin/bash
# Double-click on the Mac to run the slice 1 checks. Uses Godot from /Applications.
cd "$(dirname "$0")"
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --import >/dev/null 2>&1
"$GODOT" --headless --script res://tests/test_battle.gd
echo
read -n 1 -s -r -p "Press any key to close"
