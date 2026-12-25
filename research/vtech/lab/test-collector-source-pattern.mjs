import assert from 'node:assert/strict';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
import {auditStockConnections} from './stock-connector-contract.mjs';
import {createHash} from 'node:crypto';
import earlyPlan from './collector-source-pattern-early-increment-plan.json' with {type:'json'};
import {readFileSync} from 'node:fs';
const plan=process.env.PLAN?JSON.parse(readFileSync(process.env.PLAN,'utf8')):earlyPlan;
let runs=0,visits=0,wheelVisits=0,max=0;const signatures=new Map();
const first=makeCollectorAdder(0,0,{plan}),audit=auditStockConnections(first.assembly.manifest);
assert.equal(audit.total,255);assert.equal(audit.byStatus['illustrated-family'],226);
assert.equal(audit.byStatus['requires-junction-evidence']??0,0);
assert.equal(audit.stockFitCertified,false);
for(let rep=0;rep<10;rep++)for(let a=0;a<8;a++)for(let b=0;b<8;b++){
 const m=makeCollectorAdder(a,b,{plan}),sha=createHash('sha256'),parts=new Map(m.assembly.manifest.parts.map(p=>[p.id,p]));
 let event,n=0,lifts=0;
 while(m.assembly.cursor){event=m.assembly.step();sha.update(JSON.stringify([event.component,event.input,event.output,event.before,event.after,event.entryFrame.position,event.exitFrame.position]));n++;if(parts.get(event.component).name==='FerryElevator')lifts++;assert.ok(n<2000);}
 assert.equal(collectorAdderResult(m,event),a+b);const key=a+','+b,hash=sha.digest('hex');
 if(rep===0)signatures.set(key,hash);else assert.equal(hash,signatures.get(key));
 runs++;visits+=n;wheelVisits+=lifts;max=Math.max(max,n);
}
console.log(JSON.stringify({parts:first.assembly.manifest.parts.length,mates:audit.total,byStatus:audit.byStatus,runs,distinctInputs:signatures.size,visits,wheelVisits,max,repeatTraceExact:true,execution:'deterministic component model only',stockFitCertified:false,physicsTrials:0}));
