#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
source="$(realpath "$1")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/base" "$tmp/low"
cp "$here/replay.sh" "$tmp/low/"
sed '/\.09,\.26,\.09+z\[v\]/d' "$here/replay.sh" > "$tmp/base/replay.sh"
bash "$tmp/base/replay.sh" "$source"
bash "$tmp/low/replay.sh" "$source"
test "$(node "$here/verify-hash.mjs" "$tmp/base")" = cdd9cd5ed85e6893fcd368ec239b3423548767a6165d396e1247261a02b71f79
python3 "$here/compare.py" "$tmp/base" "$tmp/low"
