#!/bin/bash
# opens the real game for a few seconds with no window and reports any script error
cd "$(dirname "$0")/../lanternfall"
source ../engine/env.sh
"$PY" -I ../engine/runner.py 60 "$G" --headless --audio-driver Dummy --path . --quit-after 60 2>&1 | grep -aE -A2 "SCRIPT ERROR|Parse Error|Failed to load|world built"
