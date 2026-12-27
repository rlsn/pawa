#!/bin/sh
# Prints what CHANGELOG.md says about everything newer than the latest release. Several entries keep their numbers as headings.
# Run it before the new release is tagged. tools/test_next_version.sh tries it out.
cd "${1:-$(dirname "$0")/..}" || exit 1
[ -f CHANGELOG.md ] || exit 0
last=$(git tag --list 'v*' | sed -n 's/^v\([0-9]*\.[0-9]*\.[0-9]*\)$/\1/p' | sort -V | tail -1)
awk -v last="${last:-0.0.0}" '
  function newer(v,  a, b, i) { split(v, a, "."); split(last, b, "."); for (i = 1; i <= 3; i++) if (a[i] + 0 != b[i] + 0) return a[i] + 0 > b[i] + 0; return 0 }
  { sub(/\r$/, "") }
  /^## / { on = newer($2); if (on) { n++; head[n] = $0 }; next }
  on { text[n] = text[n] $0 "\n" }
  END { for (i = 1; i <= n; i++) { if (n > 1) print head[i]; printf "%s", text[i] } }' CHANGELOG.md
