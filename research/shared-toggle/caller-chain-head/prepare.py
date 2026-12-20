"""Add read-only spin to the pinned physics observer; reuse previous fixtures."""
from pathlib import Path
import sys
base, root = map(Path, sys.argv[1:])
backend = base / 'src/backends/physical.js'
raw = backend.read_text()
anchor = 'velocity: [v.x*timeScale, v.y*timeScale, v.z*timeScale],mechanisms:'
assert raw.count(anchor) == 1
backend.write_text(raw.replace(anchor,
    'velocity: [v.x*timeScale, v.y*timeScale, v.z*timeScale],'
    'angularVelocity:[body.angvel().x,body.angvel().y,body.angvel().z],mechanisms:'))
src = root / 'research/shared-toggle'
pinned = (src / 'blind-collector-next/probe.mjs').read_text()
read = pinned[:pinned.index('const empty=[];')]
read += """for(const initial of ['left','right'])await trial(initial,true,'R');
console.log(JSON.stringify(rows,null,2));
"""
(base / 'read.mjs').write_text(read)
(base / 'blind.mjs').write_text((src / 'mirrored-return/probe.mjs').read_text())
