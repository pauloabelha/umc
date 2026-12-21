#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pids=()
for rate in 960 1920; do
  for side in left right; do
    node run.mjs "$rate" "$side" > "$work/$rate-$side.jsonl" &
    pids+=("$!")
  done
done
for pid in "${pids[@]}"; do wait "$pid"; done
cat "$work"/*.jsonl
