#!/bin/sh
# Runs playtest scenes in parallel:  ./shots.sh combat build ...
i=0; for s in "$@"; do i=$((i+1)); (timeout ${T:-50} ./gd.sh --position $((i*50)),$((i*40)) --resolution 1600x900 -- --play=bot --scene=$s > shots/$s.log 2>&1) & done; wait
for s in "$@"; do echo "== $s"; grep -vE "^$|Godot Engine|OpenGL API|leaked|RID alloc|at: finalize" shots/$s.log | head -${LINES_MAX:-14}; done
