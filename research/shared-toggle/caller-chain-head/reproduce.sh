#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$D/../../.." && pwd)"
BASE="$(mktemp -d)"
trap 'rm -rf "$BASE"' EXIT
cp -r "$ROOT/src" "$ROOT/package.json" "$BASE/"
ln -s "$ROOT/node_modules" "$BASE/node_modules"
python "$ROOT/research/shared-toggle/mirrored-return/instrument.py" "$BASE"
python "$D/prepare.py" "$BASE" "$ROOT"
node "$BASE/read.mjs" downhill > "$BASE/read.json"
node "$BASE/blind.mjs" downhill > "$BASE/blind.json"
node "$D/audit.mjs" "$ROOT" "$BASE"
