// Model-only counterexample: same retained pose, different identity-labelled exits.
import assert from 'node:assert/strict';
import {compose} from '../../../../src/assembly.js';
import {device} from './library/device.mjs';
import {lever} from './library/room.mjs';

function assembly(pose){
 const m=device('merge','J');
 const rocker=lever({role:'data lever',inputs:['in'],outputs:['left','right']},'A',pose);
 return compose({id:'merge-toggle',kind:'Merge followed by rocker',inputs:['left-in','right-in'],outputs:['left','right'],
  children:[m,rocker],wires:[{from:'merge-toggle.left-in',to:'J.left'},{from:'merge-toggle.right-in',to:'J.right'},
  {from:'J.out',to:'A.in'},{from:'A.left',to:'merge-toggle.left'},{from:'A.right',to:'merge-toggle.right'}]});
}
const root=assembly(0);
const serial=[];
for(const port of root.inputs)for(const pose of [0,1])for(const type of ['B','C']){
 const session=assembly(pose).session();
 const r=session.run({[port]:[{id:'arrival',material:type}]});
 assert(r.ready);
 assert.equal(r.state.children.A.value,1-pose);
 const emitted=Object.entries(r.outputs).flatMap(([port,marbles])=>marbles.map(m=>[port,m.material]));
 assert.deepEqual(emitted,[[pose===0?'right':'left',type]]);
 serial.push({before:String(pose),after:String(r.state.children.A.value),arrivals:[[port,type]],exits:emitted});
}
// Both marbles are identified independently of material. Check every
// assignment B/B, B/C, C/B and C/C and both scheduling choices.
let results=null, mixed=null, rejection, checked=0;
for(const material1 of ['B','C'])for(const material2 of ['B','C']){
 const M1={id:'M1',material:material1},M2={id:'M2',material:material2};
 const arrivals={'left-in':[M1],'right-in':[M2]},observed=[],typed=[];
 for(const schedule of [['M1','M2'],['M2','M1']]){
  const r=root.session().run(arrivals,{schedule});
  assert(r.ready); assert.equal(r.state.children.A.value,0);
  const exits=Object.fromEntries(Object.entries(r.outputs).map(([k,v])=>[k,v.map(t=>t.id)]));
  assert.deepEqual(exits,{left:[schedule[1]],right:[schedule[0]]});
  observed.push({schedule,exits,pose:r.state.children.A.value,rocker:r.events.filter(e=>e.id==='A').map(e=>[e.token.id,e.before.value,e.output,e.after.value])});
  const types=Object.fromEntries(Object.entries(r.outputs).map(([k,v])=>[k,v.map(t=>t.material)]));
  assert.deepEqual(types,Object.fromEntries(Object.entries(exits).map(([k,ids])=>[k,ids.map(id=>id==='M1'?material1:material2)])));
  typed.push({schedule:schedule.map(id=>id==='M1'?material1:material2),exits:types,pose:r.state.children.A.value});
  checked++;
 }
 if(results===null)results=observed;else assert.deepEqual(observed,results);
 if(material1==='B'&&material2==='C')mixed=typed;
 if(material1===material2)assert.deepEqual(typed[0].exits,typed[1].exits);
 try{root.session().run(arrivals);throw Error('Missing ordering was accepted')}catch(e){assert.match(e.message,/Explicit arrival schedule required/);rejection=e.message;}
}
console.log(JSON.stringify({id:root.id,inputs:root.inputs,outputs:root.outputs,parts:root.children.map(p=>({id:p.id,kind:p.kind,leaf:!p.children.length})),wires:root.wires.map(({from,to})=>[from,to]),serial,results,mixed,rejection,checked},null,2));
