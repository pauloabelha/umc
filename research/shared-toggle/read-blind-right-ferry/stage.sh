#!/usr/bin/env bash
set -euo pipefail
self="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$self/../../.." && pwd)"
out="$1"
cp -r "$root/src" "$root/package.json" "$out/"
ln -s "$root/node_modules" "$out/node_modules"
python "$self/../read-blind-powered/prepare.py" "$out" "$root"
cp "$self/../read-blind-powered/mount.mjs" "$self/../read-blind-powered-crop/route.mjs" "$self/append.mjs" "$out/"
node "$out/mount.mjs" downhill F > "$out/original.json"
node "$out/append.mjs" "$out/original.json" "$self/../mirrored-return/receipts.json" > "$out/assembled.json"
