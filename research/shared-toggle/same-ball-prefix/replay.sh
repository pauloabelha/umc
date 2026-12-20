#!/usr/bin/env bash
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
A=research/shared-toggle/third-timing-audit
(cd "$A"; sha256sum -c frozen.sha256 >/dev/null)
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cp -r src package.json "$W/"
ln -s "$PWD/node_modules" "$W/node_modules"
python "$A/instrument.py" "$W"
cp "$A/bridge.mjs" "$W/"
sed "s/\['original','bare','solid','bare-off','solid-off'\]/['original','solid','solid-off']/; s/extra.slice(0,lastDock.length),connector,extra.slice(lastDock.length)/connector,extra/" "$A/probe.mjs" > "$W/probe.mjs"
node "$W/probe.mjs" downhill | python3 "$D/summarize.py"
