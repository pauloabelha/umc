#!/usr/bin/env bash
# Regenerate the static proof artifact from the pinned actual CPU graph.
# No execution receipts or claimed outputs are part of this artifact.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LAB="$(cd "${1:?usage: replay-gate1a-structural.sh /path/to/VTech/research/vtech/lab [generated certificates directory]}" && pwd)"
E="$HERE/../research/verified-stack/evidence/gate1/cpu"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
if [[ $# -gt 1 ]]; then C="$(cd "$2" && pwd)"
else C="$TMP/certificates"; mkdir -p "$C"; node "$LAB/test-marbly8.mjs" "$C"
fi
cd "$HERE"
lake build
d="$C/circuit.json"; l="$C/layout.json"
S="$E/structural-dispatch"; A="$E/structural-arith"; D="$E/structural-decd"
M="$E/structural-move"; R="$E/structural-ram"
node "$M/export-mov-ldi-plans.mjs" "$LAB" "$d" "$TMP/move"
cmp "$TMP/move/register-groups.json" "$M/register-groups.json"
cmp "$TMP/move/mov-ldi-plans.json" "$M/mov-ldi-plans.json"
cmp "$C/ram-projection.json" "$R/ram-projection.json"
mkdir -p "$TMP/caller-export"
cp "$LAB"/{marbly8.mjs,append-ram.mjs,register-cell.json,register-flag-logic.mjs,register-flag-word.mjs,sl-network.mjs} "$TMP/caller-export/"
cp "$S/export-caller-metadata.mjs" "$TMP/caller-export/"
(cd "$TMP/caller-export" && patch -p0 < "$S/caller-metadata.patch")
node "$TMP/caller-export/export-caller-metadata.mjs" "$d" "$TMP/callers.json"
cmp "$TMP/callers.json" "$R/callers.json"
node "$A/export-arith.mjs" "$LAB" "$d" "$TMP/callers.json" "$S/fetch-paths.json" "$TMP/arith-projection.json"
cmp "$TMP/arith-projection.json" "$A/arith-projection.json"
python3 "$D/export-decd.py" --groups "$TMP/move/groups.json" --fetch "$S/fetch-paths.json" --circuit "$d" --output "$TMP/decd-paths.json"
cmp "$TMP/decd-paths.json" "$D/decd-paths.json"
node "$R/export-ram-paths.mjs" "$d" "$l" "$TMP/callers.json" "$S/fetch-paths.json" "$TMP/ram-paths.json"
cmp "$TMP/ram-paths.json" "$R/ram-paths.json"
node "$S/combine-artifacts.mjs" "$E/structural-halt/halt-paths.json" "$S/jump-paths.json" "$S/fetch-paths.json" "$S/branches.json" "$S/D-groups.json" "$A/arith-projection.json" "$D/decd-paths.json" "$TMP/six.json"
node "$S/combine-fourteen.mjs" "$TMP/six.json" "$M/register-groups.json" "$M/mov-ldi-plans.json" "$TMP/fourteen-artifact.json"
node "$S/combine-uniform.mjs" "$TMP/fourteen-artifact.json" "$R/ram-projection.json" "$TMP/callers.json" "$TMP/ram-paths.json" "$TMP/uniform-artifact.json"
python3 - "$S/ARTIFACT-HASHES.txt" "$C" "$TMP" <<'PY'
import pathlib,hashlib,sys
manifest,certs,out=map(pathlib.Path,sys.argv[1:])
for line in manifest.read_text().splitlines():
 digest,name=line.split()
 p=certs/name if (certs/name).exists() else out/name
 assert hashlib.sha256(p.read_bytes()).hexdigest()==digest,name
print('PASS every immutable uniform artifact hash')
PY
# Exactly the seven factors of the kernel-checked uniform_factors iff.
lake env bash "$HERE/check-uniform.sh" "$d" "$l" "$TMP/uniform-artifact.json" "$TMP/factors"
lake env lean --run CheckMarbly8CanonicalCommand.lean "$d" "$l" "$TMP/callers.json"
lake env lean --run CheckCPUMoveNegatives.lean "$d" "$l" "$M/register-groups.json" "$M/mov-ldi-plans.json"
node "$R/negative-ram-path.mjs" "$TMP/uniform-artifact.json" "$TMP/negatives"
for f in "$TMP"/negatives/*.json; do
 if lake env lean --run CheckMarbly8Uniform.lean "$d" "$l" "$f" ram-path; then
   echo "UNEXPECTED acceptance: $f" >&2; exit 1
 fi
done
echo 'All uniform checks and corruption rejections completed.'
