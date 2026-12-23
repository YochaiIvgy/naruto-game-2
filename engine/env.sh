# Finds Godot and Python on this computer. Used by the other scripts here, from the lanternfall folder.
if [ "$(uname)" = "Darwin" ]; then
	for a in ../engine/Godot.app /Applications/Godot.app "$HOME/Applications/Godot.app" "$HOME/Downloads/Godot.app"; do [ -x "$a/Contents/MacOS/Godot" ] && G="$a/Contents/MacOS/Godot" && break; done
	PY=python3
else
	export APPDATA="D:\\General\\naruto game 2\\engine\\userdata" LOCALAPPDATA="D:\\General\\naruto game 2\\engine\\userdata"
	G="../engine/Godot_v4.8-stable_win64_console.exe"; PY=../engine/pyenv/Scripts/python.exe
fi
[ -n "$G" ] || { echo "Godot was not found"; exit 1; }
