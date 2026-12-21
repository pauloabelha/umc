#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$(realpath -m "$1")"
mkdir -p "$out"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
ln -s "$here/../../../node_modules" "$temp/node_modules"
sed -e '/spring.configureMotorModel/d' -e 's/configureMotorPosition(0,2400,45)/configureMotorPosition(0,.75,.025)/' "$here/gate.mjs" > "$temp/three.mjs"
sed -e 's/setLimits(-.058/setLimits(-.042/' "$temp/three.mjs" > "$temp/two.mjs"
sed 's/setCanSleep(false).setTranslation(0,-.041,0)/setCanSleep(false)/' "$temp/two.mjs" > "$temp/one.mjs"
for run in one two three; do node "$temp/$run.mjs" > "$out/$run.json"; done
node "$here/gate.mjs" > "$out/four.json"
(cd "$out"; sha256sum -c "$here/raw.sha256")
