#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
source="$(realpath "$1")"
commit=53ec1d0f4a8a1c135e747de489665cd0bcb5f59b
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
git -C "$source" archive "$commit" src package.json research/shared-toggle/one-arm research/shared-toggle/transverse/model.mjs | tar -x -C "$tmp"
ln -s "$source/node_modules" "$tmp/node_modules"
python3 - "$tmp" <<'PY'
from pathlib import Path
import sys
root=Path(sys.argv[1])
def patch(path, edits):
    p=root/path
    s=p.read_text()
    for a,b in edits:
        assert s.count(a)==1,(path,a,s.count(a))
        s=s.replace(a,b)
    p.write_text(s)
patch('src/backends/physical.js',[
 ('const p = body.translation(), v = body.linvel();','const p = body.translation(), v = body.linvel(), w = body.angvel();'),
 ('return {id, time: ticks','return {spin:[w.x,w.y,w.z],id, time: ticks')
])
patch('research/shared-toggle/one-arm/bench.mjs',[
 ('[.09,.26,.09+z[v]]','[.09,.15,.09+z[v]]'),
 ('outs.push({name,t:p.time-start,height,lateral,speed:dir*p.velocity[0]});',
  'outs.push({name,t:p.time-start,height,lateral,speed:dir*p.velocity[0],energy: [a,b].map(s=>[s.position[1],s.velocity,s.spin])});')
])
PY
cd "$tmp/research/shared-toggle/one-arm"
pids=()
for hz in 960 1920; do
  for bit in 0 1; do
    node bench.mjs "$hz" "$bit" >"$tmp/$hz-$bit.jsonl" &
    pids+=("$!")
  done
done
for pid in "${pids[@]}"; do wait "$pid"; done
cp "$tmp/"*.jsonl "$(realpath "$here")/"
