#!/bin/bash
# opens the real game for a few seconds with no window and reports any script error
cd "$(dirname "$0")/../lanternfall"
export APPDATA="D:\\General\\naruto game 2\\engine\\userdata" LOCALAPPDATA="D:\\General\\naruto game 2\\engine\\userdata"
timeout 60 ../engine/Godot_v4.8-stable_win64_console.exe --headless --audio-driver Dummy --path . --quit-after 60 2>&1 | grep -aE -A2 "SCRIPT ERROR|Parse Error|Failed to load|world built"
