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

s=p.read_text().replace('      transportContacts(id) {','''      auditFixtureTorque(id,t) {
        const rotor=mechanisms.get(id);
        rotor.resetTorques(true);rotor.addTorque({x:0,y:0,z:t},true);
      },
      auditMechanismAngle(id) {
        const q=mechanisms.get(id).rotation();return 2*Math.atan2(q.z,q.w);
      },
      auditMechanismContacts(id) {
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

s=p.read_text()
s=s.replace('const transportBodies = new Map();','const transportBodies = new Map();\n  const auditColliders=[];')
s=s.replace('        world.createCollider(collider','''        if(body.auditIsolate)collider.setCollisionGroups(0);
        const auditCollider=world.createCollider(collider''')
s=s.replace('.setRestitution(body.restitution),rigid);','.setRestitution(body.restitution),rigid);\n        if(body.id.startsWith("third/")||body.id==="extension/plate")auditColliders.push([body.id,auditCollider]);')
s=s.replace('      transportContacts(id) {','''      auditExtraPairs(id) {
        const ball=marbles.get(id).collider(0), observed=[];
        for(const [id,col] of auditColliders)world.contactPairsWith(col,other=>{
          const name=other.handle===ball.handle?"marble":transportBodies.get(other.parent()?.handle);
          if(!name||name.startsWith("third/")||name==="extension/plate")return;
          let m=0,p=0;
          world.contactPair(col,other,q=>{m+=q.numContacts();p+=q.numSolverContacts();});
          if(m||p)observed.push([id,name,m,p]);
        });
        return observed;
      },
      transportContacts(id) {''')
p.write_text(s)
