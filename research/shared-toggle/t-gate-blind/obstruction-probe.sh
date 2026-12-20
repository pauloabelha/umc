# Run from repository root; supply evidence folder as first argument.
set -euo pipefail
D="$1"; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp -r src package.json "$W"/; ln -s "$PWD/node_modules" "$W/node_modules"
python "$D/instrument.py" "$W"
python - "$W" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])/'src/backends/physical.js'
s=p.read_text().replace('      transportContacts(id) {','''      auditMechanismContacts(id) {
        const body=mechanisms.get(id), hits=new Set();
        for(let i=0;i<body.numColliders();i++){
         const source=body.collider(i);
         world.contactPairsWith(source,other=>world.contactPair(source,other,m=>{
          if(m.numSolverContacts()>0)hits.add(transportBodies.get(other.parent()?.handle));
         }));
        }
        return [...hits].sort();
      },
      transportContacts(id) {''')
p.write_text(s)
PY
sed -e 's/let latchHits=0/const obstruction=new Set(); let latchHits=0/' \
 -e '/const c=w.snapshot(e.marble.id),hits=/a\   for(const h of w.auditMechanismContacts("gate/rocker"))if(h)obstruction.add(h);' \
 -e 's/,maxZ,minY,pass/,maxZ,minY,obstruction:[...obstruction],pass/g' "$D/probe.mjs" > "$W/probe.mjs"
node "$W/probe.mjs"
