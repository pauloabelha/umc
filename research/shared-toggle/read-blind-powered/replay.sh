#!/usr/bin/env bash
set -euo pipefail
d="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$d/../../.." && pwd)"
base="$(mktemp -d)"
trap 'rm -rf "$base"' EXIT
"$d/snapshot.sh" D > "$base/bodies.json"
python "$d/screen.py" < "$base/bodies.json" > "$base/clearance.json"
node -e 'if (!require(process.argv[1]).passStrict) process.exit(1)' "$base/clearance.json"
cp -r "$root/src" "$root/package.json" "$base/"
ln -s "$root/node_modules" "$base/node_modules"
python "$root/research/shared-toggle/mirrored-return/instrument.py" "$base"
cp "$d/observe.mjs" "$base/"
node "$base/observe.mjs" "$base/bodies.json" "$d/../caller-chain-head/receipt.json"
