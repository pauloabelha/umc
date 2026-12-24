#!/bin/sh
set -eu
cd "$(dirname "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export PYTHONDONTWRITEBYTECODE=1
(cd .. && lake env lean -DwarningAsError=true --run changing-boundaries/device/Export.lean) > "$tmp/rows"
diff -u device/contracts.txt "$tmp/rows"
python3 device/replay.py > "$tmp/run"
diff -u device/results.txt "$tmp/run"
python3 device/binary.py > "$tmp/binary"
diff -u device/binary-results.txt "$tmp/binary"
cat "$tmp/run" "$tmp/binary"
