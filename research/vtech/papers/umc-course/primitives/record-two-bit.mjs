import fs from 'node:fs';
import assert from 'node:assert/strict';
import {initial,expected,fromNative,circuits,ENTER_A} from './two-bit.mjs';
import {OneBarrelNet,compareCrossing} from '../engine/one-barrel-net.mjs';
import {crossSL} from '../engine/sl-network.mjs';
const result={};
for(const name of Object.keys(circuits)){
 result[name]=[];
 for(let n=0;n<4;n++){
  const m=initial(name,n),q=m.initial.slice(),v=new OneBarrelNet(m.wire,m.initial,m.entry,{seed:7,priority:'helper',idle:'drain',terminalCount:3});
  let c=m.entry,value=n,events=[],boundaries=[],contacts=[];
  for(let lap=0;lap<(name==='counter'?4:1);lap++){
   let limit=8;
   do {
    assert(--limit);const e=crossSL(m.wire,q,c),a=v.step(x=>contacts.push(x));compareCrossing(e,a);
    c=e.next;events.push({...e,value:fromNative(q)});
   }while(c>=0&&c!==ENTER_A);
   const spec=expected(name,value);assert.equal(c,spec.exit);assert.equal(fromNative(q),spec.value);value=spec.value;
   boundaries.push({value,cursor:c,visits:events.length,contacts:v.contacts,debt:v.debt});
  }
  result[name].push({initial:n,wire:Array.from(m.wire),events,boundaries,contacts});
 }
}
fs.writeFileSync(new URL('two-bit-traces.json',import.meta.url),JSON.stringify(result,null,2));
