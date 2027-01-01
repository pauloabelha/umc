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
for test in test-availability.mjs test-transition-records.mjs test-physical-plan.mjs library/test.mjs library/test-tables.mjs test.mjs test-{room-geometry,rocker-net,jump-source,shared-room-physical-gate,decjz-reuse}.mjs m08/test-assembly.mjs mechanisms/test-init.mjs ../m56/test-part-appearance.mjs appearance/{test-bit,test-return,room-test}.mjs; do
  echo "$test"
  node "$test"
done
node relay/test.mjs
node relay/check-lean.mjs
bash audit/verify.sh
node audit/transport.mjs
node library/test-optimizer.mjs > /dev/null
node compact/wheel-test.mjs quick
node compact/verify.mjs
node compact-room/verify.mjs
node joint-room/test-plan.mjs
node joint-room/test-contract.mjs > /dev/null
node joint-room/audit.mjs
node joint-room/confluence-test.mjs quick > /dev/null
node joint-room/relay-test.mjs quick swapped > /dev/null
node joint-room/verify.mjs
node shared-physics/stability/verify.mjs
node library/test-powered.mjs | cmp - library/powered.jsonl
node library/test-powered.mjs compact | cmp - compact-room/semantic.jsonl
node returns/helper-test.mjs semantic
node m18/test-mouth.mjs quick >/dev/null
node merge/test-feed.mjs --quick >/dev/null
node shared-physics/test.mjs smoke >/dev/null
node shared-physics/test.mjs cuts >/dev/null
node loop/test.mjs --quick
node loop/test-simple.mjs | cmp - loop/simple.jsonl
node m08/test-dynamics.mjs | cmp - m08/dynamics-receipt.json
node m08/test-ports.mjs | cmp - m08/ports.jsonl
node mechanisms/test.mjs | cmp - mechanisms/receipt.jsonl
node separation/test-sorter.mjs
node separation/verify.mjs
node connected/test-contract.mjs | cmp - <(gzip -dc connected/semantic.jsonl.gz)
node rf-physics/verify.mjs
node rf-physics/test-contract.mjs
node rf-physics/geometry.mjs > /dev/null
node connected/test-display.mjs
node connected/test-geometry.mjs
node connected/neck-test.mjs > /dev/null
node connected/verify.mjs
node discharge/test-wheel.mjs
node discharge/short.mjs
node discharge/reuse.mjs
node discharge/reuse.mjs --pilots
node discharge/verify.mjs
node discharge/dwell.mjs
if [[ "${1:-}" == "--full" ]]; then
  node library/test.mjs --programs
  node compact/verify.mjs --replay
  bash discharge/earlier.sh
  node discharge/test-wheel.mjs --replay
  node discharge/short.mjs --replay
  node discharge/reuse.mjs --replay
  node discharge/reuse.mjs --compare
  node discharge/verify.mjs --replay
  node discharge/verify.mjs --compare
  node discharge/dwell.mjs --replay
  bash discharge/grid.sh | cmp - <(gzip -dc discharge/grid.jsonl.gz)
  node connected/neck-assay.mjs --merge2 --refine discharge/grid.jsonl.gz | cmp - <(gzip -dc discharge/refine.jsonl.gz)
  { node compact/wheel-test.mjs validate --trim; node compact/wheel-test.mjs cuts --trim; } | cmp - <(gzip -dc discharge/wheel.jsonl.gz | tail -60)
  node library/test-optimizer.mjs --all | LC_ALL=C sort | cmp - <(gzip -dc library/optimization.jsonl.gz)
  node shared-physics/test.mjs blind >/dev/null
  node m18/test-mouth.mjs | cmp - m18/mouth.jsonl
  node merge/test-feed.mjs | cmp - merge/receipt.jsonl
  node m08/neck-validate.mjs | cmp - receipts/umc-neck-validation.jsonl
fi
echo "Booklet checks passed."
