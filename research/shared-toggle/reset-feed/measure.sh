#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
pids=()
for hz in 960 1920; do
  for bit in left right; do
    node "${1:-screen.mjs}" "$hz" "$bit" > "$tmp/$hz-$bit" &
    pids+=("$!")
  done
done
for pid in "${pids[@]}"; do wait "$pid"; done
cat "$tmp"/{960,1920}-{left,right}
