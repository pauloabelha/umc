#!/usr/bin/env bash
set -euo pipefail
self="$(cd "$(dirname "$0")" && pwd)"
base="$(mktemp -d)"
trap 'rm -rf "$base"' EXIT
"$self/stage.sh" "$base"
python "$self/static.py" < "$base/assembled.json"
