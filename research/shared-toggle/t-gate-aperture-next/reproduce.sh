#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cp -r src package.json "$W/"
ln -s "$PWD/node_modules" "$W/node_modules"
python "$D/instrument.py" "$W"
cp "$D/probe.mjs" "$W/"
node "$W/probe.mjs" "${1:?6 or 12 mm}"
