#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(realpath "$1")"
out="$(realpath "$2")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
ln -s "$root/node_modules" "$tmp/node_modules"
(cd "$root"; sha256sum -c "$here/sources.sha256" >&2)
python3 "$root/research/shared-toggle/lift-fixed-feed/make.py" "$root/research/shared-toggle/lift-tray-reset/reset.mjs" > "$tmp/base.mjs"
python3 "$here/observe.py" "$tmp/base.mjs" > "$tmp/observe.mjs"
node "$tmp/observe.mjs" "$root" > "$out/base.json" &
base=$!
node "$tmp/observe.mjs" "$root" stop-cuts > "$out/cuts.json" &
cuts=$!
wait "$base"; wait "$cuts"
