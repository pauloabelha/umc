#!/usr/bin/env bash
# Reproduce the conditional Gate 1 foundations using the pinned VTech lab.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LAB="$(cd "${1:?usage: replay-gate1.sh /path/to/VTech/research/vtech/lab}" && pwd)"
EVIDENCE="$HERE/../research/verified-stack/evidence/gate1"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$HERE"
lake build
lake env lean --run ExportRegister.lean > "$TMP/register.json"
cmp "$TMP/register.json" "$EVIDENCE/register-cell.json"
node "$EVIDENCE/test-register-native.mjs" "$LAB" "$TMP/register.json"
node "$LAB/test-ripple-alu.mjs" "$HERE/RippleBitBlueprint.lean"
lake env lean RippleWordExport.lean > "$TMP/words.tsv"
node "$LAB/test-ripple-word-export.mjs" "$TMP/words.tsv"
node "$EVIDENCE/tree-ram12-replay.mjs" "$LAB/sl-network.mjs"
ALU="$EVIDENCE/shared-alu"
node "$ALU/build-regalu.mjs" "$LAB" "$TMP/register.json" "$TMP/regalu.json" > "$TMP/build-log.json"
node "$ALU/emit-regalu-lean.mjs" "$TMP/regalu.json" "$TMP/RegisterALUData.lean"
cmp "$TMP/RegisterALUData.lean" "$HERE/RegisterALUData.lean"
lake env lean --run ExportRegisterALU.lean > "$TMP/lean-regalu.json"
node "$ALU/test-regalu-native.mjs" "$LAB" "$TMP/register.json" "$TMP/regalu.json" "$TMP/lean-regalu.json"
lake env lean --run ExportSerialRAM12.lean > "$TMP/serial.json"
cmp "$TMP/serial.json" "$EVIDENCE/serial-ram/serial-ram12-export.json"
node "$EVIDENCE/serial-ram/serial-ram12-replay-export.mjs" "$LAB/sl-network.mjs" "$TMP/serial.json"
