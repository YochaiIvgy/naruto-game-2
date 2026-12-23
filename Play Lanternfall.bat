@echo off
rem Starts Lanternfall. Saves, logs and caches stay inside this folder.
cd /d "%~dp0"
if not exist "engine\userdata" mkdir "engine\userdata"
set "APPDATA=%~dp0engine\userdata"
set "LOCALAPPDATA=%~dp0engine\userdata"
start "" "engine\Godot_v4.8-stable_win64.exe" --path "lanternfall" %*
