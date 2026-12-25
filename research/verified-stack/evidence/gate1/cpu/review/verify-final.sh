#!/usr/bin/env bash
# Run from any repository; pass the pinned prior-art root, actual CPU certificates and generated review fixtures.
set -euo pipefail
P="$(cd "${1:?prior-art root}" && pwd)"
C="$(cd "${2:?CPU certificates}" && pwd)"
R="$(cd "${3:?generated review fixtures}" && pwd)"
cd "$P"
run(){ lake env lean --run CheckMarbly8.lean "$@"; }
reject(){ local msg="$1"; shift; if run "$@"; then echo "UNEXPECTED ACCEPT $msg" >&2; exit 1; else echo "PASS rejected $msg"; fi; }
for x in empty bad-initial bad-final bad-rom; do reject "$x" "$C/circuit.json" "$C/layout.json" "$R/$x-chain.json" chain; done
reject spoof-marker "$C/circuit.json" "$R/bad-marker-layout.json" "$R/bad-marker-receipt.json"
reject capacity-as-success "$C/circuit.json" "$C/layout.json" "$R/overflow.json"
run "$C/circuit.json" "$C/layout.json" "$C/receipts.json" chain
