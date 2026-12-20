#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "${1:?repo root}" && pwd)"
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
ln -s "$ROOT/node_modules" "$W/node_modules"
cp "$D/probe.mjs" "$W/"
node "$W/probe.mjs" "$ROOT"
