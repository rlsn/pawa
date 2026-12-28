#!/bin/sh
# Builds the browser version into build/web. Fails if Godot reports an error.
stop() { tail -20 build/log.txt; exit 1; }
cd "$(dirname "$0")"; rm -rf build/web; mkdir -p build/web
themes="mus_lady mus_lady2 mus_lady3 $(ls game/tools/scores | sed 's/\(.*\)\.js/mus_boss_\1 fight_boss_\1/')"
whole=1; for f in mus_title mus_plains fight_plains mus_deep fight_deep mus_boss $themes; do [ -f game/audio/$f.wav ] || whole=; done
[ "$whole" ] || node game/tools/make_music.js > /dev/null || exit 1      # composed here, not kept in git
[ -d game/.godot/imported ] || ./gd.sh --headless --import > /dev/null 2>&1
cp CHANGELOG.md game/data/changelog.md || exit 1      # for the button on the title screen, see ui/changes.gd
./gd.sh --headless --export-release Web ../build/web/index.html > build/log.txt 2>&1 || stop
./gd.sh --headless --export-pack Music ../build/web/music.pck >> build/log.txt 2>&1 || stop      # the tunes of the other biomes, fetched while you play
grep -E "ERROR|rror:" build/log.txt | grep -vE "leaked|RID alloc" && exit 1
for f in $themes; do cp game/.godot/imported/$f.wav-*.sample build/web/$f.sample || { echo "no $f"; exit 1; }; done      # each boss's own music, fetched when you come near it, see core/sfx.gd
node tools/patch_engine.js build/web && cp web-extra/* build/web/ && node tools/make_site.js build/web && node tools/shaders.js build/web || exit 1
[ -s build/web/index.wasm ] && [ -s build/web/index.pck ] && [ -s build/web/music.pck ] || { echo "export incomplete"; stop; }
ls -la build/web | awk 'NF > 8 {print $5, $9}'
