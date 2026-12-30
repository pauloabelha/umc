// Model-only counterexample: same retained pose, different material-labelled exits.
import assert from 'node:assert/strict';
import {compose} from '../../../../src/assembly.js';
import {device} from './library/device.mjs';
import {lever} from './library/room.mjs';

const m=device('merge','M');
const rocker=lever({role:'data lever',inputs:['in'],outputs:['left','right']},'A',0);
const root=compose({id:'merge-toggle',kind:'Merge followed by rocker',inputs:['first','second'],outputs:['left','right'],
 children:[m,rocker],wires:[{from:'merge-toggle.first',to:'M.left'},{from:'merge-toggle.second',to:'M.right'},
 {from:'M.out',to:'A.in'},{from:'A.left',to:'merge-toggle.left'},{from:'A.right',to:'merge-toggle.right'}]});
const B={id:'B',material:'B'},C={id:'C',material:'C'},arrivals={first:[B],second:[C]};
const results=[];
for(const schedule of [['B','C'],['C','B']]){
 const r=root.session().run(arrivals,{schedule});
 assert(r.ready);
 assert.equal(r.state.children.A.value,0);
 const exits=Object.fromEntries(Object.entries(r.outputs).map(([k,v])=>[k,v.map(t=>t.material)]));
 assert.deepEqual(exits,{left:[schedule[1]],right:[schedule[0]]});
 results.push({schedule,exits,pose:r.state.children.A.value,rocker:r.events.filter(e=>e.id==='A').map(e=>[e.token.material,e.before.value,e.output,e.after.value])});
}
let rejection;
try{root.session().run(arrivals);throw Error('Missing ordering was accepted')}catch(e){assert.match(e.message,/Explicit arrival schedule required/);rejection=e.message;}
console.log(JSON.stringify({id:root.id,inputs:root.inputs,outputs:root.outputs,parts:root.children.map(p=>({id:p.id,kind:p.kind,leaf:!p.children.length})),wires:root.wires.map(({from,to})=>[from,to]),results,rejection},null,2));
