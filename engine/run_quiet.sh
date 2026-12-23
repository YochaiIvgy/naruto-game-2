#!/bin/bash
# usage: run_test.sh <seconds> <game args...>   Runs the game off-screen and stops early on script errors.
cd "$(dirname "$0")/../lanternfall"
source ../engine/env.sh
T=$1; shift
[ -n "$SKIP_IMPORT" ] || "$PY" -I ../engine/runner.py 110 "$G" --headless --path . --import 2>&1 | grep -aE -A3 'ERROR' | head -30 > ../engine/import.log
if [ -z "$SKIP_IMPORT" ] && [ -s ../engine/import.log ]; then cat ../engine/import.log; exit 1; fi
"$PY" -I ../engine/runner.py $T "$G" --headless --path . --max-fps 60 --audio-driver Dummy -- "$@" 2>&1 | grep -avE '^\s*$' | grep -av "BUG: Unref\|string_name.cpp" | awk -f ../engine/quietlog.awk | head -90
