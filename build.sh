#!/bin/sh
# Builds the browser version into build/web. Fails if Godot reports an error.
cd "$(dirname "$0")"; rm -rf build/web; mkdir -p build/web
[ -f game/audio/mus_deep.wav ] && [ -f game/audio/fight_deep.wav ] && [ -f game/audio/mus_boss.wav ] || node game/tools/make_music.js > /dev/null || exit 1      # composed here, not kept in git
[ -d game/.godot/imported ] || ./gd.sh --headless --import > /dev/null 2>&1
./gd.sh --headless --export-release Web ../build/web/index.html > build/log.txt 2>&1
./gd.sh --headless --export-pack Music ../build/web/music.pck >> build/log.txt 2>&1      # the tunes of the other biomes, fetched while you play
grep -E "ERROR|rror:" build/log.txt | grep -vE "leaked|RID alloc" && exit 1
cp web-extra/* build/web/ && node tools/make_site.js build/web || exit 1
[ -s build/web/index.wasm ] && [ -s build/web/index.pck ] && [ -s build/web/music.pck ] || { echo "export incomplete"; tail -20 build/log.txt; exit 1; }
ls -la build/web | awk 'NF > 8 {print $5, $9}'
