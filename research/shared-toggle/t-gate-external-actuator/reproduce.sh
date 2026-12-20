#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cp -r src package.json "$W/"
ln -s "$PWD/node_modules" "$W/node_modules"
if [[ ${2:-} == distances ]]; then
  python "$D/instrument-distances.py" "$W"
  sed 's/hits:\[\.\.\.hits\],pass:/hits:[...hits].map(JSON.parse),pass:/' "$D/probe.mjs" > "$W/probe.mjs"
else
  python "$D/instrument.py" "$W"
  cp "$D/probe.mjs" "$W/"
fi
node "$W/probe.mjs"
