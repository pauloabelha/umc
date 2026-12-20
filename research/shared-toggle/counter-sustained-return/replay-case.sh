#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
case_name="$1-$2-$3"
frozen="matrix/$case_name.json.gz"
[[ -f "$frozen" ]] || frozen="checkpoint-00/$case_name.json.gz"
out="$(mktemp)"
trap 'rm -f "$out"' EXIT
sha256sum -c frozen.sha256 >&2
node launch.mjs ../../.. "$1" "$2" "$3" > "$out"
gzip -dc "$frozen" | cmp - "$out"
printf '%s\n' "$case_name: exact replay"
