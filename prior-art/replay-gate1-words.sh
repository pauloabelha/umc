#!/usr/bin/env bash
# Replay the word-level experiments using the pinned VTech laboratory.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LAB="$(cd "${1:?usage: replay-gate1-words.sh /path/to/VTech/research/vtech/lab}" && pwd)"
E="$HERE/../research/verified-stack/evidence/gate1"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$HERE"
lake build
lake env lean --run ExportRegister.lean > "$TMP/register.json"
cmp "$TMP/register.json" "$E/register-cell.json"
lake env lean --run ExportRegisterALUWord.lean > "$TMP/regalu-word.json"
node "$E/shared-alu-word/test-regalu-word.mjs" "$LAB" "$TMP/register.json" "$E/shared-alu/regalu.json" "$TMP/regalu-word.json"
node "$LAB/test-register-logic.mjs" "$TMP/register.json" "$HERE/RegisterLogicData.lean"
node "$LAB/test-register-logic-word.mjs" "$TMP/register.json"
lake env lean RegisterLogicWordExport.lean > "$TMP/logic-word.tsv"
node "$LAB/test-register-logic-word-export.mjs" "$TMP/register.json" "$TMP/logic-word.tsv"
lake env lean RegisterLogicWordPortExport.lean > "$TMP/logic-ports.tsv"
node "$LAB/test-register-logic-word-ports.mjs" "$TMP/register.json" "$TMP/logic-ports.tsv"
node "$LAB/test-register-logic-distinct.mjs" "$TMP/register.json" "$HERE/RegisterLogicDistinctData.lean"
node "$LAB/test-register-logic-full-word.mjs" "$TMP/register.json"
node "$LAB/compare-logic-completions.mjs" "$TMP/register.json"
lake env lean RegisterLogicFullWordExport.lean > "$TMP/full-word.tsv"
node "$LAB/test-register-logic-full-word-export.mjs" "$TMP/register.json" "$TMP/full-word.tsv"
lake env lean --run ExportSerialRAMGeneral.lean > "$TMP/general-ram.json"
cmp "$TMP/general-ram.json" "$E/serial-general/serial-general-export.json"
node "$E/serial-general/serial-general-replay.mjs" "$LAB/sl-network.mjs" "$TMP/general-ram.json"
lake env lean --run ExportSharedAddress4.lean > "$TMP/shared-address.json"
cmp "$TMP/shared-address.json" "$E/shared-address/shared-address-export.json"
node "$E/shared-address/shared-address-replay.mjs" "$LAB/sl-network.mjs" "$TMP/shared-address.json"
BUS="$E/bus"
lake env lean --run ExportSerialRAM12.lean > "$TMP/serial.json"
node "$BUS/build-bus.mjs" "$LAB" "$TMP/register.json" "$E/shared-alu/regalu.json" "$TMP/regalu-word.json" "$TMP/serial.json" "$TMP/bus.json"
node "$BUS/emit-bus-lean.mjs" "$TMP/bus.json" "$TMP/BusData.lean"
cmp "$TMP/BusData.lean" "$HERE/BusData.lean"
lake env lean --run ExportBus.lean > "$TMP/lean-bus.json"
cmp "$TMP/lean-bus.json" "$BUS/lean-bus.json"
lake env lean --run CheckBus.lean "$BUS/bus-witness.json"
lake env lean --run CheckBus.lean --all
node "$BUS/test-bus-native.mjs" "$LAB" "$TMP/register.json" "$TMP/bus.json"
python - "$BUS/bus-witness.json" "$TMP" <<'PY'
import copy, json, pathlib, sys
w=json.loads(pathlib.Path(sys.argv[1]).read_text())
for kind in ('old','state','skip'):
    z=copy.deepcopy(w)
    if kind=='old': z['events'][0]['old'] ^= 1
    elif kind=='state': z['expected'][0] ^= 1
    else: z['events'].pop(2)
    pathlib.Path(sys.argv[2],kind+'.json').write_text(json.dumps(z))
PY
for kind in old state skip; do
  if lake env lean --run CheckBus.lean "$TMP/$kind.json"; then
    echo "ERROR: corrupted $kind receipt accepted" >&2
    exit 1
  fi
done
echo "PASS three corrupted witness rejections"
