#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin ]]; then
    echo "The native game requires macOS with Apple's Swift command-line tools."
    exit 1
fi
mkdir -p builds
build_dir="$(mktemp -d "$PWD/builds/session.XXXXXX")"
app="$build_dir/Tosche.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp Resources/arena.js Resources/combat.js Resources/iron-warden.json Checks/arena-check.js "$app/Contents/Resources/"
xcrun --sdk macosx swiftc -O main.swift Warden.swift -o "$app/Contents/MacOS/Tosche"
/usr/bin/codesign --force --sign - "$app"
/usr/bin/codesign --verify --strict "$app"
"$app/Contents/MacOS/Tosche" --check
if [[ "${1:-}" == "--render" ]]; then
    "$app/Contents/MacOS/Tosche" --check --render "$build_dir/Iron-Blockade.png"
    test -s "$build_dir/Iron-Blockade.png"
fi
echo "Verified app: $app"
if [[ "${1:-}" != "--check" ]]; then /usr/bin/open -n "$app"; fi
