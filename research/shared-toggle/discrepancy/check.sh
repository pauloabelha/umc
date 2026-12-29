#!/usr/bin/env bash
# Lean Std plus the paper's existing definition of a balanced observation.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export LEAN_PATH="$tmp"
lean --version
(
  cd ../universality
  lean -DwarningAsError=true -o "$tmp/Balance.olean" Balance.lean
)
for unit in Discrepancy Routing Mechanics Walk Short Cerny; do
  lean -DwarningAsError=true -o "$tmp/$unit.olean" "$unit.lean" | tee "$tmp/$unit.log"
  if grep -E 'sorryAx|ofReduceBool|ofReduceNat' "$tmp/$unit.log"; then exit 1; fi
done
python3 -B compare_orders.py
python3 -B -m unittest -v test_forest
