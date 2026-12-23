#!/bin/sh
# Builds the browser version into build/web. Fails if Godot reports an error.
cd "$(dirname "$0")"; rm -rf build/web; mkdir -p build/web
[ -d game/.godot/imported ] || ./gd.sh --headless --import > /dev/null 2>&1
./gd.sh --headless --export-release Web ../build/web/index.html > build/log.txt 2>&1
grep -E "ERROR|rror:" build/log.txt | grep -vE "leaked|RID alloc" && exit 1
cp web-extra/* build/web/
[ -s build/web/index.wasm ] && [ -s build/web/index.pck ] || { echo "export incomplete"; tail -20 build/log.txt; exit 1; }
ls -la build/web | awk 'NF > 8 {print $5, $9}'
