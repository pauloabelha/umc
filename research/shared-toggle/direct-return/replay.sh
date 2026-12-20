#!/bin/bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
root=${1:?checkout root}
Q="$root/research/shared-toggle/blind-return-dock"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r "$root/src" "$root/package.json" "$work/"
ln -s "$root/node_modules" "$work/node_modules"
python3 "$Q/instrument.py" "$work"
python3 - "$work" <<'PY'
import sys
from pathlib import Path
p=Path(sys.argv[1])/'src/backends/physical.js'
s=p.read_text()
old='const p = body.translation(), v = body.linvel();'
assert s.count(old)==1
s=s.replace(old,old+' const a = body.angvel();')
old='mechanisms:this.mechanismSnapshot()'
assert s.count(old)==1
p.write_text(s.replace(old,'angular:[a.x,a.y,a.z], '+old))
PY
cp "$Q/probe.mjs" "$work/"
node "$work/probe.mjs" downhill > "$work/spin.json"
cp "$D/audit.mjs" "$work/"
node "$work/audit.mjs" "$work/spin.json" "$Q/receipts.json"
