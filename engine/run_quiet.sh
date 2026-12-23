#!/bin/bash
# usage: run_test.sh <seconds> <game args...>   Runs the game off-screen and stops early on script errors.
cd "$(dirname "$0")/../lanternfall"
export APPDATA="D:\\General\\naruto game 2\\engine\\userdata" LOCALAPPDATA="D:\\General\\naruto game 2\\engine\\userdata"
G="../engine/Godot_v4.8-stable_win64_console.exe"; T=$1; shift
[ -n "$SKIP_IMPORT" ] || timeout 110 "$G" --headless --path . --import 2>&1 | grep -aE -A3 'ERROR' | head -30 > ../engine/import.log
if [ -z "$SKIP_IMPORT" ] && [ -s ../engine/import.log ]; then cat ../engine/import.log; exit 1; fi
../engine/pyenv/Scripts/python.exe -I ../engine/runner.py $T "$G" --headless --path . --max-fps 60 --audio-driver Dummy -- "$@" 2>&1 | grep -avE '^\s*$' | grep -av "BUG: Unref\|string_name.cpp" | awk -f ../engine/quietlog.awk | head -90
