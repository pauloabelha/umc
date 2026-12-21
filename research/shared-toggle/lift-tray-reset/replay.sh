#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(realpath "$1")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
(cd "$root"; sha256sum -c "$here/source.sha256" >&2)
ln -s "$root/node_modules" "$tmp/node_modules"
cp "$here/reset.mjs" "$tmp/"
node "$tmp/reset.mjs" "$root" > "$tmp/raw.json"
python3 "$here/summarize.py" "$tmp/raw.json"
