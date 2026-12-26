#!/bin/sh
# Builds the browser version into build/web. Fails if Godot reports an error.
stop() { tail -20 build/log.txt; exit 1; }
cd "$(dirname "$0")"; rm -rf build/web; mkdir -p build/web
[ -f game/audio/mus_deep.wav ] && [ -f game/audio/fight_deep.wav ] && [ -f game/audio/mus_boss.wav ] && [ -f game/audio/mus_lady3.wav ] || node game/tools/make_music.js > /dev/null || exit 1      # composed here, not kept in git
[ -d game/.godot/imported ] || ./gd.sh --headless --import > /dev/null 2>&1
cp CHANGELOG.md game/data/changelog.md || exit 1      # for the button on the title screen, see ui/changes.gd
./gd.sh --headless --export-release Web ../build/web/index.html > build/log.txt 2>&1 || stop
./gd.sh --headless --export-pack Music ../build/web/music.pck >> build/log.txt 2>&1 || stop      # the tunes of the other biomes, fetched while you play
grep -E "ERROR|rror:" build/log.txt | grep -vE "leaked|RID alloc" && exit 1
node tools/patch_engine.js build/web && cp web-extra/* build/web/ && node tools/make_site.js build/web && node tools/shaders.js build/web || exit 1
[ -s build/web/index.wasm ] && [ -s build/web/index.pck ] && [ -s build/web/music.pck ] || { echo "export incomplete"; stop; }
ls -la build/web | awk 'NF > 8 {print $5, $9}'
