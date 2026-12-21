#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
source="$(realpath "$1")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
rev=53ec1d0f4a8a1c135e747de489665cd0bcb5f59b
git -C "$source" show "$rev:research/shared-toggle/one-arm/wires.txt" > "$tmp/wires.txt"
cp "$here/../return-cycle-150/replay.sh" "$tmp/"
bash "$tmp/replay.sh" "$source"
python3 "$here/budget.py" "$tmp" "$tmp/wires.txt"
