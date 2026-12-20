#!/bin/bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cp -r "${1:?checkout root}/src" "${1:?checkout root}/package.json" "$W/"
cp "$D"/{probe,bridge}.mjs "$W/"
node "$W/probe.mjs"
