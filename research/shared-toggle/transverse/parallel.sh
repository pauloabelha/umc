#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
export out
printf '%s\n' '960 left' '960 right' '1920 left' '1920 right' |
  xargs -P "${JOBS:-4}" -n 2 bash -c 'node "$1" "$3" "$4" "$2" > "$out/$3-$4"' _ "$1" "${2:-}"
cat "$out"/{960,1920}-{left,right}
