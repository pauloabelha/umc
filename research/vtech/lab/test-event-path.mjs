import assert from 'node:assert/strict';
import {makeCollectorAdder} from './collector-adder-machine.mjs';
import {eventPath,atFraction} from './event-path.mjs';
import {readFileSync} from 'node:fs';
const opts=process.env.PLAN?{plan:JSON.parse(readFileSync(process.env.PLAN,'utf8'))}:{};
let paths=0,boundaries=0,n=0;for(let a=0;a<8;a++)for(let b=0;b<8;b++){
 const m=makeCollectorAdder(a,b,opts),p=new Map(m.assembly.manifest.parts.map(p=>[p.id,p]));
 while(m.assembly.cursor){
  const c=m.assembly.cursor,s=m.assembly.state,e=m.assembly.peek();assert.deepEqual(m.assembly.cursor,c);assert.deepEqual(m.assembly.state,s);
  const path=eventPath(p.get(e.component),e);
  if(path){assert.deepEqual(atFraction(path,0),path[0]);assert.ok(atFraction(path,1).every((x,i)=>Math.abs(x-path.at(-1)[i])<1e-8));paths++;}
  else {assert.ok(['TGate','FerryElevator'].includes(p.get(e.component).name)||p.get(e.component).name.startsWith('M03'));boundaries++;}
  assert.deepEqual(m.assembly.step(),e);assert.deepEqual(m.assembly.scenePart(e.component).state,e.after);n++;
 }
}
console.log(JSON.stringify({cases:64,events:n,checkedPathEvents:paths,boundaryOnlyEvents:boundaries,previewIsNonMutating:true}));
