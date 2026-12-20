#!/usr/bin/env bash
set -euo pipefail
d="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$d/../../.." && pwd)"
base="$(mktemp -d)"
trap 'rm -rf "$base"' EXIT
cp -r "$root/src" "$root/package.json" "$base/"
ln -s "$root/node_modules" "$base/node_modules"
python "$d/prepare.py" "$base" "$root"
cp "$d/"{mount,route,route-A,route-B,route-C}.mjs "$base/"
node "$base/mount.mjs" downhill "${1:-D}"
