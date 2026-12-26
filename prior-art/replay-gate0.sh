#!/usr/bin/env bash
set -euo pipefail
# Run from any directory, after lake build, with exact VTech lab checkout.
# Usage: replay-gate0.sh /path/to/VTech/research/vtech/lab [output-dir]
root=$(cd "$(dirname "$0")" && pwd)
lab=$(cd "${1:?Path to pinned VTech lab required}" && pwd)
out=${2:-$(mktemp -d)}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$root"
node gate0-import-check.mjs "$lab" "$out"
cmp certificates/gate0-cpu136.json "$out/gate0-cpu136.json"
node gate0-game-receipt.mjs "$lab" "$out/gate0-game-receipt.json" 0
node gate0-game-receipt.mjs "$lab" "$out/gate0-game-square4.json" 4
(cd "$out"; sha256sum -c <<'CHECK'
cafdebbdcff6703ab7bb0348249ff753e844bc5fa7c1621cf5218c95fa7ab545  gate0-full-compact.json
f1601704f02280516e6b8b517d2b79cbf3b89b8beaa5c9f00b5411c9c63553c6  gate0-game-receipt.json
30bbae12f36485d3d468c617292a577c9aff2fed3a68b03c759e6f7fd76062d2  gate0-game-square4.json
CHECK
)
ulimit -s 262144
check() { lake env lean -DwarningAsError=true --run CheckFullImport.lean "$out/gate0-full-compact.json" "$1"; }
check "$out/gate0-game-receipt.json"
check "$out/gate0-game-square4.json"
python - "$out" <<'PY'
import json, pathlib, sys, copy
d=pathlib.Path(sys.argv[1]); x=json.loads((d/'gate0-game-receipt.json').read_text())
for name in ('old','state','skipped'):
    m=copy.deepcopy(x)
    if name=='old': m['events'][0]['old'] ^= 1
    elif name=='state': m['expected'][100] ^= 1
    else: del m['events'][2]
    (d/f'reject-{name}.json').write_text(json.dumps(m,separators=(',',':'))+'\n')
PY
for variant in old state skipped; do
    set +e
    check "$out/reject-$variant.json" > "$out/reject-$variant.log" 2>&1
    rc=$?
    set -e
    cat "$out/reject-$variant.log"
    if [[ "$rc" != 1 ]] || ! grep -qx 'Rejected instruction receipt' "$out/reject-$variant.log"; then
        echo "FAIL: invalid rejection or corruption accepted: $variant (rc=$rc)" >&2
        exit 1
    fi
    echo "PASS: rejected $variant by the instruction checker"
done
