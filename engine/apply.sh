#!/bin/bash
# apply.sh <edit.py>  Applies a change, and puts the old scripts back if the game no longer loads.
cd "$(dirname "$0")"; B=backup_$(basename "$1" .py); rm -rf tmp_restore; mkdir -p "$B"; cp ../lanternfall/scripts/*.gd "$B"/
PY=python3; [ -x pyenv/Scripts/python.exe ] && PY=pyenv/Scripts/python.exe
$PY -I "scripts/$1" ../lanternfall/scripts || { cp "$B"/*.gd ../lanternfall/scripts/; echo "EDIT FAILED, restored"; exit 1; }
out=$(bash ./check_loads.sh); echo "$out"
if echo "$out" | grep -q "ERROR\|Failed" || ! echo "$out" | grep -q "world built"; then mkdir -p broken; cp ../lanternfall/scripts/*.gd broken/; cp "$B"/*.gd ../lanternfall/scripts/; echo "DID NOT LOAD, restored"; exit 1; fi
echo "loads fine"
