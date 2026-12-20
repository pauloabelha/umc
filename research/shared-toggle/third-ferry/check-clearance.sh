#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cp -r src package.json "$W/"
cp "$D"/{clearance,bridge}.mjs "$W/"
node "$W/clearance.mjs"
