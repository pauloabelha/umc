#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?provide a scratch output directory}")
mkdir -p "$out"
cd "$(dirname "$0")"
sha256sum -c frozen.sha256
(cd ../counter-first-return-taper && sha256sum -c frozen.sha256 &&
  PREFLIGHT=1 node replay.mjs ../../.. | python3 static.py | cmp clearance.json -)
export out
for control in intact return-cut; do
  for hz in 960 1920; do
    for initial in 0 1 2 3; do
      echo "$initial $hz $control"
    done
  done
done | xargs -P "${JOBS:-4}" -n 3 bash -c '
  node replay.mjs ../../.. "$@" > "$out/$1-$2-$3.json"
' _
node summarize.mjs "$out"
