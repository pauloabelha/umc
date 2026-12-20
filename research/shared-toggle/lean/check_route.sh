#!/usr/bin/env bash
# Run from the Lean project; optional path is the matching UMC checkout.
set -euo pipefail
lake build
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
lake env lean --run Trace.lean > "$tmp/lean.csv"
node route_trace.mjs "${1:-../../..}" > "$tmp/route.csv"
diff -u "$tmp/lean.csv" "$tmp/route.csv"
printf 'Lean ↔ SemanticExecution: %s exact matching CSV rows.\n' "$(wc -l < "$tmp/lean.csv")"
