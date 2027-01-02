#!/bin/sh
# Builds the browser version into build/web, or with "windows" the one for Windows into build/windows. Fails if Godot reports an error.
stop() { tail -20 build/log.txt; exit 1; }
step() { echo "$(date +%T) $*"; }      # to see what takes long
cd "$(dirname "$0")"; out=build/${1:-web}; case $out in build/web | build/windows) ;; *) echo "build.sh [windows]"; exit 1 ;; esac
rm -rf $out; mkdir -p $out
themes="mus_terrace mus_lady $(ls game/tools/scores | sed 's/\(.*\)\.js/mus_boss_\1 fight_boss_\1/')"
whole=1; for f in mus_title mus_plains fight_plains mus_deep fight_deep mus_boss $themes; do [ -f game/audio/$f.wav ] || whole=; done
[ "$whole" ] || node game/tools/make_music.js > /dev/null || exit 1      # composed here, not kept in git
[ -d game/.godot/imported ] || ./gd.sh --headless --import > /dev/null 2>&1
step the classic map
cp CHANGELOG.md game/data/changelog.md || exit 1      # for the button on the title screen, see ui/changes.gd
rm -f game/data/classic.bin; ./gd.sh --headless -s tools/bake_classic.gd > build/log-classic.txt 2>&1; [ -s game/data/classic.bin ] || { tail -20 build/log-classic.txt; exit 1; }      # what World.once() need not work out again
if [ "$out" = build/windows ]; then      # one file with everything in it
  step export
  ./gd.sh --headless --export-release Windows ../build/windows/PAWA.exe > build/log-windows.txt 2>&1 || { tail -20 build/log-windows.txt; exit 1; }
  grep -E "ERROR|rror:" build/log-windows.txt | grep -vE "leaked|RID alloc" && exit 1
  [ "$(wc -c < build/windows/PAWA.exe)" -gt 100000000 ] || { echo "export incomplete"; exit 1; }      # the music alone is most of that
  step done; ls -la build/windows | awk 'NF > 8 {print $5, $9}'; exit
fi
step export
./gd.sh --headless --export-release Web ../build/web/index.html > build/log.txt 2>&1 || stop
step music
./gd.sh --headless --export-pack Music ../build/web/music.pck >> build/log.txt 2>&1 || stop      # the tunes of the other biomes, fetched while you play
grep -E "ERROR|rror:" build/log.txt | grep -vE "leaked|RID alloc" && exit 1
for f in $themes; do cp game/.godot/imported/$f.wav-*.sample build/web/$f.sample || { echo "no $f"; exit 1; }; done      # each boss's own music and the terrace's, fetched when you come near, see core/sfx.gd
step pages
node tools/patch_engine.js build/web && cp web-extra/* build/web/ && node tools/make_site.js build/web || exit 1
step shaders
node tools/shaders.js build/web || exit 1
[ -s build/web/index.wasm ] && [ -s build/web/index.pck ] && [ -s build/web/music.pck ] || { echo "export incomplete"; stop; }
step done; ls -la build/web | awk 'NF > 8 {print $5, $9}'
