#!/bin/bash
# Double-click on the Mac to run all the checks. Uses Godot from /Applications.
cd "$(dirname "$0")"
GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --import >/dev/null 2>&1
OUT=$("$GODOT" --headless --script res://tests/test_battle.gd 2>&1)
echo "$OUT"
echo
if echo "$OUT" | grep -q "SCRIPT ERROR"; then
  echo "SCRIPT ERRORS FOUND: some checks may not have run. See above."
fi
read -n 1 -s -r -p "Press any key to close"
