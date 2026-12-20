#!/bin/bash
set -euo pipefail
d="$(cd "$(dirname "$0")" && pwd)"
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cp -r "${1:?checkout}/src" "$1/package.json" "$w/"
cp "$d/observe.mjs" "$w/"
node "$w/observe.mjs"
