import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
let runs=0,visits=0,wheelVisits=0,max=0;const signatures=new Map();
for(let rep=0;rep<10;rep++)for(let a=0;a<8;a++)for(let b=0;b<8;b++){
 const m=makeCollectorAdder(a,b),sha=createHash('sha256'),parts=new Map(m.assembly.manifest.parts.map(p=>[p.id,p]));
 let event,n=0,lifts=0;
 while(m.assembly.cursor){event=m.assembly.step();sha.update(JSON.stringify([event.component,event.input,event.output,event.before,event.after,event.entryFrame.position,event.exitFrame.position]));n++;if(parts.get(event.component).name==='FerryElevator')lifts++;assert.ok(n<1000);}
 assert.equal(collectorAdderResult(m,event),a+b);
 const key=a+','+b,hash=sha.digest('hex');if(rep===0)signatures.set(key,hash);else assert.equal(hash,signatures.get(key));
 runs++;visits+=n;wheelVisits+=lifts;max=Math.max(max,n);
}
console.log(JSON.stringify({runs,distinctInputs:signatures.size,visits,wheelVisits,max,repeatTraceExact:true,execution:'deterministic component model only',stockFitCertified:false,physicsTrials:0}));
