#!/usr/bin/env bash
# Regenerate all named Marbly-8 artifacts; do not store raw 17MiB receipt chains in Git.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LAB="$(cd "${1:?usage: replay-gate1a.sh /path/to/VTech/research/vtech/lab}" && pwd)"
E="$HERE/../research/verified-stack/evidence/gate1"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$HERE"
lake build
lake env lean --run ExportRegister.lean > "$TMP/register.json"
cmp "$TMP/register.json" "$E/register-cell.json"
node "$LAB/test-register-flag-word.mjs" "$TMP/register.json"
lake env lean RegisterFlagWordExport.lean > "$TMP/flags.tsv"
node "$LAB/test-register-flag-word-export.mjs" "$TMP/register.json" "$TMP/flags.tsv"
lake env lean --run ExportCallMux.lean > "$TMP/mux.json"
cmp "$TMP/mux.json" "$E/call-mux/mux.json"
node "$E/call-mux/test-mux.mjs" "$LAB" "$TMP/mux.json"
lake env lean --run ExportMarbly8RAM.lean > "$TMP/marbly8-ram.json"
mkdir -p "$TMP/ram-fixture" "$TMP/gate1-marbly8-ram" "$TMP/gate1-marbly8-ready"
node "$E/marbly8-ram/test-shared-ram.mjs" "$LAB/sl-network.mjs" "$TMP/register.json" "$TMP/marbly8-ram.json" "$TMP/ram-fixture"
for f in load store; do
 lake env lean --run CheckSharedRAM8.lean "$TMP/ram-fixture/shared-ram8.json" "$TMP/ram-fixture/$f-receipt.json"
 if lake env lean --run CheckSharedRAM8.lean "$TMP/ram-fixture/shared-ram8.json" "$TMP/ram-fixture/$f-reject.json"; then exit 1; fi
done
cp "$E/marbly8-ram/append-ram.mjs" "$TMP/gate1-marbly8-ram/"
cp "$E/marbly8-ram/ready/emit-ready.mjs" "$TMP/gate1-marbly8-ready/"
node "$TMP/gate1-marbly8-ready/emit-ready.mjs" "$LAB/sl-network.mjs" "$TMP/register.json" "$TMP/marbly8-ram.json" "$TMP/gate1-marbly8-ready" "$TMP/gate1-marbly8-ready"
for a in 0 7 15; do
 for f in store load; do
  lake env lean --run CheckSharedRAM8Ready.lean "$TMP/ram-fixture/shared-ram8.json" "$TMP/gate1-marbly8-ready/ready-$f-$a.json"
 done
done
if lake env lean --run CheckSharedRAM8Ready.lean "$TMP/ram-fixture/shared-ram8.json" "$TMP/gate1-marbly8-ready/ready-bad.json"; then exit 1; fi
mkdir -p "$TMP/certificates" "$TMP/review"
node "$LAB/test-marbly8.mjs" "$TMP/certificates"
node "$LAB/test-receipt-fast.mjs" "$TMP/certificates"
python3 - "$LAB/receipt-manifest.json" "$TMP/certificates" <<'PY'
import json,hashlib,pathlib,sys
m=json.loads(pathlib.Path(sys.argv[1]).read_text());d=pathlib.Path(sys.argv[2])
for name,h in m.items():
 assert hashlib.sha256((d/name).read_bytes()).hexdigest()==h,name
print('PASS exact four generated CPU artifact hashes')
PY
# Independent review, including negative fixtures and named successful chain.
node "$E/cpu/review/audit.mjs" "$LAB" "$TMP/review"
python3 "$E/cpu/review/make-negative-fixtures.py" "$TMP/certificates" "$TMP/review"
bash "$E/cpu/review/verify-final.sh" "$HERE" "$TMP/certificates" "$TMP/review"
# Exact original RAM projection within CPU.
C="$TMP/certificates"
for i in 53 55; do
 lake env lean --run CheckMarbly8RAMProjection.lean "$C/circuit.json" "$C/layout.json" "$C/ram-projection.json" "$C/receipt$i.json"
done
node "$E/cpu/structural-halt/export-halt-path.mjs" "$C/circuit.json" "$C/layout.json" "$TMP/halt-paths.json"
cmp "$TMP/halt-paths.json" "$E/cpu/structural-halt/halt-paths.json"
lake env lean --run CheckMarbly8Halt.lean "$C/circuit.json" "$C/layout.json" "$TMP/halt-paths.json"
