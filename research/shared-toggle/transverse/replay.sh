#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

sha256sum -c sources.sha256
node screen.mjs | cmp screen.json -
for run in lip open offset tracks center; do
  script=$run
  if [[ $run == lip ]]; then script=open; fi
  echo "Replaying $run"
  bash parallel.sh "$script.mjs" "$run" > "$tmp/out"
  gzip -dc "$run.jsonl.gz" | cmp - "$tmp/out"
done
python3 audit.py | cmp summary.json -
