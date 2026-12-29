#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
node inlets.mjs >"$tmp/inputs"
balances=(2.5 2.6 2.7)
pids=()
for b in "${balances[@]}"; do
  node ../connected/neck-assay.mjs --merge2 --taper --balance="$b" "$tmp/inputs" >"$tmp/$b" &
  pids+=("$!")
done
for pid in "${pids[@]}"; do wait "$pid"; done
for b in "${balances[@]}"; do cat "$tmp/$b"; done
