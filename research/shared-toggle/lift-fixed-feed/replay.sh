#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(realpath "$1")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
(cd "$root"; sha256sum -c "$here/sources.sha256" >&2)
ln -s "$root/node_modules" "$tmp/node_modules"
python3 "$here/make.py" "$root/research/shared-toggle/lift-tray-reset/reset.mjs" > "$tmp/feed.mjs"
node "$tmp/feed.mjs" "$root" > "$tmp/raw.json"
python3 "$here/summarize.py" "$tmp/raw.json"
