"""Instrument an isolated source copy without changing world integration."""
from pathlib import Path
import sys
p=Path(sys.argv[1])/'src/backends/physical.js'
s=p.read_text().replace('const mechanisms=new Map();','const mechanisms=new Map();\n  const transportBodies = new Map();')
s=s.replace('if(body.drive) driven.push', 'transportBodies.set(rigid.handle, body.id);\n      if(body.drive) driven.push')
s=s.replace('      mechanismSnapshot()', '''      transportContacts(id) {
        const source = marbles.get(id).collider(0), hits = new Set();
        world.contactPairsWith(source, other => {
          world.contactPair(source, other, m => {
            if(m.numSolverContacts()>0)hits.add(transportBodies.get(other.parent().handle));
          });
        });
        return [...hits].sort();
      },
      mechanismSnapshot()''')
p.write_text(s)
