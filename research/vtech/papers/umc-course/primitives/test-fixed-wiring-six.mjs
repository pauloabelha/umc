import assert from 'node:assert/strict';
import {initial,entries,decode,expected} from './fixed-wiring-six.mjs';
import {crossSL} from '../engine/sl-network.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../engine/one-barrel-net.mjs';
const ops=['inc','decjz'],visits=[[2,12],[4,2],[2,4],[8,2]];
let sequences=0,requests=0,idealCrossings=0,nativeRuns=0,nativeCrossings=0,contacts=0,debt=0;
function execute(wire,q,op,value,net){
 let cursor=entries[op],calls=0;
 while(cursor>=0){
  assert(calls<12);
  const a=crossSL(wire,q,cursor);
  if(net){compareCrossing(a,net.step());assert(equalBits(q,net.bits));net.balance();}
  cursor=a.next;calls++;
 }
 const e=expected(value,op);
 assert.equal(decode(q),e.value);assert.equal(cursor,e.exit);
 assert.equal(calls,visits[value][ops.indexOf(op)]);
 return {value:e.value,calls};
}
for(let start=0;start<4;start++)for(let word=0;word<4096;word++){
 const {wire,initial:q}=initial(start,'inc');let value=start;
 for(let i=0;i<12;i++){const x=execute(wire,q,ops[(word>>i)&1],value);value=x.value;requests++;idealCrossings+=x.calls;}
 sequences++;
}
const policies=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:100},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))];
for(let value=0;value<4;value++)for(const op of ops)for(const schedule of policies){
 const {wire,initial:q,entry,terminalCount}=initial(value,op);
 const net=new OneBarrelNet(wire,q,entry,{...schedule,terminalCount});
 const x=execute(wire,q,op,value,net);
 nativeRuns++;nativeCrossings+=x.calls;contacts+=net.contacts;debt+=net.debt;
}
console.log(JSON.stringify({sequences,requests,idealCrossings,nativeRuns,nativeCrossings,contacts,debt},null,2));
