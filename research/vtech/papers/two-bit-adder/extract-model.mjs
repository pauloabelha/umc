import {makeCollectorAdder} from '../../lab/collector-adder-machine.mjs';
import plan from '../../lab/collector-adder2-plan.json' with {type:'json'};
import {partProjection} from '../../lab/bound-scene.mjs';
const m=makeCollectorAdder(0,0,{width:2,plan});
const m1=makeCollectorAdder(0,1,{width:2,plan});
const byName=new Map();
for (const p of m.assembly.scene()) if(!byName.has(p.name)) byName.set(p.name,p);
const rows=[...byName.values(),m1.assembly.scenePart('b0')];
console.log(JSON.stringify(rows.map(p=>({id:p.id,name:p.name,state:p.state,faces:partProjection(p,{unit:.06}).parts,ports:p.ports}))));
