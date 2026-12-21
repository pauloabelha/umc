#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
(cd ../universality && lake env lean --run ../one-arm/Netlist.lean) | cmp wires.txt -
pids=()
for rate in 960 1920; do
  for bit in 0 1; do
    node bench.mjs "$rate" "$bit" > "$work/$rate-$bit.jsonl" &
    pids+=("$!")
  done
done
for pid in "${pids[@]}"; do wait "$pid"; done
cat "$work"/*.jsonl
