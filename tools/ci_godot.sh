#!/bin/sh
# Fetches Godot and its templates for the web and for Windows for a Linux CI machine, checking them against Godot's published sums.
#   tools/ci_godot.sh <folder>      then set GODOT=<folder>/godot
set -eu
V=4.8; DIR=$1; URL=https://github.com/godotengine/godot/releases/download/$V-stable
T="$HOME/.local/share/godot/export_templates/$V.stable"; mkdir -p "$DIR" "$T"
if [ ! -x "$DIR/godot" ] || [ ! -f "$DIR/windows_release_x86_64.exe" ]; then
  W=$(mktemp -d); cd "$W"
  for f in Godot_v$V-stable_linux.x86_64.zip Godot_v$V-stable_export_templates.tpz SHA512-SUMS.txt; do curl -fsSLO --retry 3 "$URL/$f"; done
  sha512sum -c --ignore-missing --strict SHA512-SUMS.txt
  unzip -q Godot_v$V-stable_linux.x86_64.zip; mv Godot_v$V-stable_linux.x86_64 "$DIR/godot"; chmod +x "$DIR/godot"
  unzip -qj Godot_v$V-stable_export_templates.tpz templates/version.txt templates/web_nothreads_debug.zip templates/web_nothreads_release.zip templates/windows_release_x86_64.exe -d "$DIR"
  rm -rf "$W"
fi
cp "$DIR/version.txt" "$DIR"/web_nothreads_*.zip "$DIR/windows_release_x86_64.exe" "$T/"
"$DIR/godot" --version
