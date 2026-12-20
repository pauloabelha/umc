#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE="$(mktemp -d)"
trap 'rm -rf "$BASE"' EXIT
cp -r src package.json "$BASE/"
ln -s "$PWD/node_modules" "$BASE/node_modules"
python "$D/instrument.py" "$BASE"
cp "$D/probe.mjs" "$BASE/"
node "$BASE/probe.mjs" "${1:?baseline or guide}" "${2:-}"
