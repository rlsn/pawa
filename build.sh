#!/bin/sh
# Builds the browser version into build/web
set -e
cd "$(dirname "$0")"; mkdir -p build/web
./gd.sh --headless --export-release Web ../build/web/index.html 2>&1 | grep -E "ERROR|WARN|rror:" || true
ls -la build/web | awk '{print $5, $9}'
