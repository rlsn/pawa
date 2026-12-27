#!/bin/sh
# Prints the version that the commit checked out here should be released as, or nothing when players would get nothing new.
#   config/version in game/project.godot or the top entry of CHANGELOG.md is higher than every release: that version, the higher of the two
#   otherwise: the latest release with its last number one higher
# Needs the whole history with its tags. tools/test_next_version.sh tries it out.
cd "${1:-$(dirname "$0")/..}" || exit 1
want=$(sed -n 's/^config\/version="\([0-9]*\.[0-9]*\.[0-9]*\)"$/\1/p' game/project.godot)
[ -n "$want" ] || { echo "config/version in game/project.godot is not a version such as 1.2.3" >&2; exit 1; }
log=$(sed -n 's/^## \([0-9]*\.[0-9]*\.[0-9]*\)[[:space:]]*$/\1/p' CHANGELOG.md 2> /dev/null | head -1)      # the notes and the number must not drift apart
want=$(printf '%s\n' "$want" "$log" | sort -V | tail -1)
last=$(git tag --list 'v*' | sed -n 's/^v\([0-9]*\.[0-9]*\.[0-9]*\)$/\1/p' | sort -V | tail -1)
[ -n "$last" ] || { echo "$want"; exit; }
[ "$want" = "$last" ] || [ "$(printf '%s\n' "$want" "$last" | sort -V | tail -1)" != "$want" ] || { echo "$want"; exit; }
# what ends up at the players: the game, its page and the servers, not the tests or the texts about them
git diff --quiet "v$last" HEAD -- game web-extra server rooms cloudflare build.sh tools/make_site.js tools/patch_engine.js tools/shaders.js tools/ci_godot.sh ':!game/tools' ':!server/test.js' ':!cloudflare/test.js'
case $? in 0) exit ;; 1) echo "${last%.*}.$((${last##*.} + 1))" ;; *) exit 1 ;; esac
