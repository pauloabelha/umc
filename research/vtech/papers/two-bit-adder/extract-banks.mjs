import {makeCollectorAdder} from '../../lab/collector-adder-machine.mjs';
import plan from '../../lab/collector-adder2-plan.json' with {type:'json'};
import {partProjection} from '../../lab/bound-scene.mjs';
const m=makeCollectorAdder(3,0,{width:2,plan});
const ids=['b0','wire0-0','b1','s0','wire2-0','s1','wire3-0','s2'];
console.log(JSON.stringify(ids.map(id=>{const p=m.assembly.scenePart(id);return {id,p:p.position,state:p.state,faces:partProjection(p,{unit:.06}).parts}})));
