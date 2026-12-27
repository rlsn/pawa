#!/bin/sh
# Tries next_version.sh and release_notes.sh on a small repository of its own.
set -e
next=$(cd "$(dirname "$0")" && pwd)/next_version.sh; dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT; cd "$dir"
git init -q .; mkdir -p game/tools; n=0
save() { git add -A; git -c user.name=test -c user.email=test@localhost -c commit.gpgsign=false commit -qm "$1"; }
version() { echo "config/version=\"$1\"" > game/project.godot; save "$1"; }
is() { got=$(sh "$next" "$dir"); [ "$got" = "$2" ] || { echo "FAIL $1: '$got' instead of '$2'"; exit 1; }; n=$((n + 1)); }
version 0.4.0; is "the first release" 0.4.0
git tag v0.4.0; is "nothing new" ""
echo a > README.md; save text; echo a > game/tools/test.gd; save test; is "only texts and tests" ""
echo a > game/a.gd; save game; is "a change to the game" 0.4.1
git tag v0.4.1; echo b > game/a.gd; save more; is "counts on from the last release, not from the file" 0.4.2
git tag v0.4.9; git tag v0.4.10; echo c > game/a.gd; save more; is "10 comes after 9" 0.4.11
version 0.5.0; is "a big step by hand" 0.5.0
git tag v0.5.0; git tag vtest; echo d > game/a.gd; save more; is "small steps after it" 0.5.1
version 0.3.0; is "never backwards" 0.5.1
printf '# Changelog\n\n## 0.5.1\n\n- one\n\n## 0.5.0\n\n- old\n' > CHANGELOG.md; save log; is "the changelog agrees" 0.5.1
notes() { got=$(sh "$(dirname "$next")/release_notes.sh" "$dir" | grep . | tr '\n' ' '); [ "$got" = "$2" ] || { echo "FAIL $1: '$got' instead of '$2'"; exit 1; }; n=$((n + 1)); }
notes "one entry needs no heading" "- one "
printf '# Changelog\n\n## 0.5.10\n\n- two\n\n## 0.5.9\n\n- one\n\n## 0.5.0\n\n- old\n' > CHANGELOG.md; save log; is "the changelog is ahead" 0.5.10
notes "everything since the last release" "## 0.5.10 - two ## 0.5.9 - one "
git tag v0.5.10; is "nothing new after it" ""; notes "and nothing to say" ""
version oops; if sh "$next" "$dir" 2> /dev/null; then echo "FAIL a broken version is an error"; exit 1; fi
echo "next version: $((n + 1)) checks passed"
