#!/usr/bin/env bash
# Rebuild the original public game and static website without a hosting account.
set -euo pipefail
cd "$(dirname "$0")/.."
npm ci --prefix site --ignore-scripts --no-audit --no-fund
./tools/public-export.sh
./tools/godot --headless --audio-driver Dummy --path public-game --script "$PWD/site/extract.gd" -- "$PWD/site/build/models"
if [[ ${1:-} == --capture ]]; then
    python3 site/build.py --preview
    python3 site/capture.py
fi
python3 site/build.py
