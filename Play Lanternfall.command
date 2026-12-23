#!/bin/bash
# Starts Lanternfall on a Mac. Double-click it. Needs Godot 4.8 (free, https://godotengine.org/download/macos), normally in Applications.
cd "$(dirname "$0")" || exit 1
G=""
for a in "engine/Godot.app" "/Applications/Godot.app" "$HOME/Applications/Godot.app" "$HOME/Downloads/Godot.app"; do [ -x "$a/Contents/MacOS/Godot" ] && G="$a/Contents/MacOS/Godot" && break; done
if [ -z "$G" ]; then echo "Godot 4.8 was not found. Get it from https://godotengine.org/download/macos and put Godot.app into Applications."; open "https://godotengine.org/download/macos"; read -r -p "Press Enter to close."; exit 1; fi
# the first start on a new computer has to prepare the models and pictures once
if [ ! -d "lanternfall/.godot/imported" ]; then echo "First start: preparing models and pictures. This takes a few minutes, only this once."; "$G" --headless --path lanternfall --import; fi
exec "$G" --path lanternfall "$@"
