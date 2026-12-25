#!/usr/bin/env bash
set -euo pipefail
base="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
lean --version
cp "$base/UMCFormal.lean" "$tmp/"
cp "$base/../universality/Relay.lean" "$tmp/"
cp "$base/PoseEncoding.lean" "$tmp/"
cd "$tmp"
lean -DwarningAsError=true -o UMCFormal.olean UMCFormal.lean
lean -DwarningAsError=true -o Relay.olean Relay.lean
LEAN_PATH="$tmp" lean -DwarningAsError=true PoseEncoding.lean | tee audit.txt
if grep -Eq 'sorryAx|depends on axioms: \[[^]]*(Classical.choice|sorryAx)' audit.txt; then
  echo 'Unexpected axiom dependency' >&2
  exit 1
fi
python3 - <<'PY'
import re
for report in re.findall(r'depends on axioms: \[([^]]*)\]',open('audit.txt').read()):
 assert set(map(str.strip,report.split(','))) <= {'propext','Quot.sound'}, report
PY
