#!/usr/bin/env bash
# Reproduce direct and compiled lessons without overwriting their evidence.
set -euo pipefail
cd "$(dirname "$0")"
if [[ "${1:-}" == "--browser" ]]; then
  export UMC_URL="${UMC_URL:-http://127.0.0.1:4173}"
  for test in test-browser.mjs test-*-browser.mjs test-physics-window.mjs mechanisms/test-skins-browser.mjs appearance/{room,test-views}-browser.mjs; do
    echo "$test"
    node "$test"
  done
  exit
fi
for test in test.mjs test-{room-geometry,rocker-net,jump-source,shared-room-physical-gate,decjz-reuse}.mjs m08/test-assembly.mjs mechanisms/test-init.mjs appearance/{test-bit,test-return,room-test}.mjs; do
  echo "$test"
  node "$test"
done
bash audit/verify.sh
node loop/test.mjs --quick
node m08/test-dynamics.mjs | cmp - m08/dynamics-receipt.json
node m08/test-ports.mjs | cmp - m08/ports.jsonl
node mechanisms/test.mjs | cmp - mechanisms/receipt.jsonl
if [[ "${1:-}" == "--full" ]]; then
  node m08/neck-validate.mjs | cmp - receipts/umc-neck-validation.jsonl
  node loop/test.mjs --replay
fi
echo "Booklet checks passed."
