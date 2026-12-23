#!/bin/sh
# Shortcut:  ./gd.sh <godot args>
exec "${GODOT:-/d/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}" --path "$(dirname "$0")/game" "$@"
