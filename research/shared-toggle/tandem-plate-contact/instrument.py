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
s=p.read_text().replace('const transportBodies = new Map();','const transportBodies = new Map();\n      const plateColliders=[];')
s=s.replace('        world.createCollider(collider','        if(body.auditSensor)collider.setSensor(true);\n        const actual=world.createCollider(collider').replace('.setRestitution(body.restitution),rigid);','.setRestitution(body.restitution),rigid);\n        if(body.id==="bridge/plate")plateColliders.push(actual);')
s=s.replace('      transportContacts(id) {','''      auditPlate(id) {
        const ball=marbles.get(id).collider(0), contacts=[];
        world.contactPairsWith(ball,other=>{
          const name=transportBodies.get(other.parent()?.handle)??null;
          if(name!=="bridge/plate"&&name!==null)return;
          const manifolds=[];
          world.contactPair(ball,other,m=>manifolds.push({solver:m.numSolverContacts(),tracked:m.numContacts()}));
          contacts.push({name,manifolds});
        });
        return {contacts,plates:plateColliders.map(c=>({handle:c.handle,sensor:c.isSensor(),registered:transportBodies.get(c.parent()?.handle),intersection:world.intersectionPair(ball,c)}))};
      },
      transportContacts(id) {''')
p.write_text(s)
