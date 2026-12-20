#!/bin/bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(realpath "$1")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cp "$root/research/shared-toggle/minsky-parity-third/Phase3.lean" "$here/Left.lean" "$d/"
cd "$d"
lean -o Phase3.olean Phase3.lean >/dev/null
LEAN_PATH="$d${LEAN_PATH:+:$LEAN_PATH}" lean Left.lean
