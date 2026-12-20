#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp -r src package.json "$T/"
ln -s "$PWD/node_modules" "$T/node_modules"
python "$D/instrument.py" "$T"
cp "$D/probe.mjs" "$T/"
for offset in -.001 0 .001; do
  for speed in 0 .05 .10; do
    node "$T/probe.mjs" downhill '' "$offset" "$speed" | gzip -n -9 >"${1:?output dir}/trial-$offset-$speed.json.gz"
  done
done
