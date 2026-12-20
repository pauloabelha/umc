#!/usr/bin/env bash
set -euo pipefail
root=$(cd "${1:?checkout root}" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
ln -s "$root/src" "$scratch/src"
cp "$here/audit.mjs" "$scratch/"
node "$scratch/audit.mjs" "$root"
