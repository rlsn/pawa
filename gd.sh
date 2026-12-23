#!/bin/sh
# Shortcut:  ./gd.sh <godot args>
# Uses $GODOT, else the path in .godot-path (not tracked), else `godot` on the PATH.
cd "$(dirname "$0")"
[ -z "$GODOT" ] && [ -f .godot-path ] && GODOT=$(cat .godot-path)
exec "${GODOT:-godot}" --path game "$@"
