#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
old="$here/../read-blind-powered"
base="$(mktemp -d)"
trap 'rm -rf "$base"' EXIT
cp -r "$root/src" "$root/package.json" "$base/"
ln -s "$root/node_modules" "$base/node_modules"
python "$old/prepare.py" "$base" "$root"
cp "$old/mount.mjs" "$here/route.mjs" "$base/"
node "$base/mount.mjs" downhill E > "$base/bodies.json"
python "$old/screen.py" < "$base/bodies.json" > "$base/screen.json"
if [[ "${1:-physics}" = static ]]; then cat "$base/screen.json"; exit; fi
node -e 'if (!require(process.argv[1]).passStrict) process.exit(1)' "$base/screen.json"
python "$root/research/shared-toggle/mirrored-return/instrument.py" "$base"
cp "$old/observe.mjs" "$base/"
node "$base/observe.mjs" "$base/bodies.json" "$here/../caller-chain-head/receipt.json" > "$base/raw.json"
node "$here/report.mjs" "$base/raw.json"
