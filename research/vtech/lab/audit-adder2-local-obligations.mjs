// Source-bound coverage and deterministic local fault sensitivity.
// This tests the production model, NOT hardware or a proof of stock fit.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {Circuit} from '../../../src/circuit.js';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
import {stockAdderQualification} from './stock-adder-qualification.mjs';
import plan from './collector-adder2-plan.json' with {type:'json'};
const ids=['b0','b1','s0','s1','s2'], poses=['left','right'];
const key=(id,p)=>id+'/'+p;
const stateKey=m=>JSON.stringify([m.assembly.cursor,ids.map(id=>m.assembly.stateOf(id))]);
const flip=p=>p==='left'?'right':'left';
const hash=createHash('sha256').update(readFileSync(new URL('./collector-adder2-plan.json',import.meta.url))).digest('hex');
const qualification=stockAdderQualification(makeCollectorAdder(0,0,{width:2,plan}).assembly);
const manifest=makeCollectorAdder(0,0,{width:2,plan}).assembly.manifest;
const local=new Map(ids.flatMap(id=>poses.map(p=>[key(id,p),{gate:id,before:p,occurrences:0,inputPairs:[],firstWitness:null}])));
const edges=new Map(manifest.wires.map(w=>[key(w.from.component,w.from.port),{from:key(w.from.component,w.from.port),to:key(w.to.component,w.to.port),occurrences:0,inputPairs:[],firstWitness:null}]));
const baseline=new Map();
function run(a,b,mutant=null){
  const m=makeCollectorAdder(a,b,{width:2,plan}), seen=new Map(), fired=new Set(), visited=new Set();let n=0,last=null,cycle=null;
  // Because the only mutable state owners of this fixed model are these
  // five toggles, a repeated complete state+cursor certifies a cycle in
  // this deterministic finite system, including the deterministic mutant.
  assert.deepEqual(Object.entries(m.assembly.state).filter(([,v])=>v!==null).map(([k])=>k).sort(),ids);
  while(m.assembly.cursor){
    const k=stateKey(m);
    if(seen.has(k)){cycle={first:seen.get(k),repeat:n,period:n-seen.get(k)};break;}
    seen.set(k,n);
    const e=m.assembly.step();last=e;n++;
    // Count all leaf arrivals and actual physical-model port transitions.
    if(ids.includes(e.component)){
      const k=key(e.component,e.before);visited.add(k);
      if(mutant&&k===mutant.key)fired.add(k);
      if(!mutant){
        assert.equal(e.output,e.before);assert.equal(e.after,flip(e.before));
        const r=local.get(k);r.occurrences++;if(!r.inputPairs.some(p=>p[0]===a&&p[1]===b))r.inputPairs.push([a,b]);r.firstWitness??={a,b,visit:n};
      }
    }
    if(!ids.includes(e.component)){assert.equal(e.before,null);assert.equal(e.after,null);}
    if(e.next&&!mutant){const edge=edges.get(key(e.component,e.output));assert.equal(edge.to,key(e.next.component,e.next.port));edge.occurrences++;if(!edge.inputPairs.some(p=>p[0]===a&&p[1]===b))edge.inputPairs.push([a,b]);edge.firstWitness??={a,b,visit:n};}
    // Finite-state upper bound: at most (all input ports) × 2^5 states.
    // Any overrun is a checker error, not evidence of physical nontermination.
    assert.ok(n<=manifest.parts.reduce((s,p)=>s+Object.values(p.ports).filter(x=>x.direction==='input').length,0)*32);
  }
  const result=cycle?null:collectorAdderResult(m,last);
  return {a,b,visits:n,result,termination:cycle?'cycle':result===null?'fault':'halt',cycle,
    finalBits:ids.map(id=>m.assembly.stateOf(id)),visited:[...visited],triggered:fired.size>0};
}
for(let a=0;a<4;a++)for(let b=0;b<4;b++){
 const r=run(a,b);assert.equal(r.result,a+b);assert.equal(r.termination,'halt');baseline.set(a+','+b,r);
}
const faults=[];
for(const row of local.values())for(const kind of ['suppress-write','wrong-exit']){
 const k=key(row.gate,row.before),mutant={key:k,kind};
 const original=Circuit.prototype.pass;let hits=0;const failures=[];const equivalent=[];
 try{
  Circuit.prototype.pass=function(id,marble,input,state){
    const r=original.call(this,id,marble,input,state);
    if(key(id,state)!==k)return r;
    hits++;
    return kind==='suppress-write'?{...r,state}:{...r,output:flip(r.output)};
  };
  // An unvisited local rule cannot cause a first divergence. Execute only
  // the positive-coverage input pairs; mark unexercised cases explicitly.
  for(const [a,b] of row.inputPairs){
    const normal=baseline.get(a+','+b),m=run(a,b,mutant);
    assert.ok(m.triggered);
    const externalDifference=m.termination!=='halt'||m.result!==normal.result;
    const stateDifference=!externalDifference&&JSON.stringify(m.finalBits)!==JSON.stringify(normal.finalBits);
    const record={a,b,result:m.result,termination:m.termination,visits:m.visits,cycle:m.cycle,finalBits:m.finalBits};
    if(externalDifference||stateDifference)failures.push({...record,externalDifference,stateDifference});
    else equivalent.push(record);
  }
 }finally{Circuit.prototype.pass=original;}
 faults.push({gate:row.gate,before:row.before,kind,exercisedPairs:row.inputPairs.length,skippedByBaselineCoverage:16-row.inputPairs.length,hits,failures,equivalent});
}
assert.equal([...local.values()].filter(r=>r.occurrences>0).length,9);
assert.equal([...local.values()].find(r=>r.gate==='s2'&&r.before==='right').occurrences,0);
assert.equal(qualification.openConnectionFamilies.length,21);
const open=qualification.openConnectionFamilies.map(e=>({...e,coverage:edges.get(e.from)}));
assert.ok(open.every(e=>e.coverage?.occurrences>0));
// Smallest integrated smoke suite for all actually reachable local rules
// and every connected model edge. Exhaust all subsets of the 16 inputs.
// This cannot replace the full arithmetic oracle or local hardware tests.
const obligations=[...local.values(),...edges.values()].filter(r=>r.occurrences>0);
const pairs=[...baseline.values()].map(r=>[r.a,r.b]);
const masks=pairs.map(([a,b])=>obligations.reduce((bits,r,i)=>r.inputPairs.some(p=>p[0]===a&&p[1]===b)?bits|(1n<<BigInt(i)):bits,0n));
const all=(1n<<BigInt(obligations.length))-1n;
let best=17, suites=[];
for(let subset=1;subset<1<<pairs.length;subset++){
 let count=0,covered=0n;for(let i=0;i<pairs.length;i++)if(subset&(1<<i)){count++;covered|=masks[i];}
 if(count>best||covered!==all)continue;
 if(count<best){best=count;suites=[];}
 suites.push(pairs.filter((_,i)=>subset&(1<<i)));
}
assert.ok(suites.length>0);
const report={planSha256:hash,scope:'Exact placed semantic model only. No stock fit, mechanical reliability or physical qualification.',
  minimalIntegratedSmokeSuite:{minimumInputPairs:best,suites,obligations:obligations.length,exhaustedSubsets:65535,scope:"Route and local rule coverage, not all-input correctness."},
  baseline:[...baseline.values()],localRules:[...local.values()],openConnections:open,allEdges:[...edges.values()],faults,
  counts:{baselinePairs:baseline.size,localRules:local.size,coveredLocalRules:[...local.values()].filter(r=>r.occurrences>0).length,
  connectedEdges:edges.size,coveredEdges:[...edges.values()].filter(r=>r.occurrences>0).length,openConnections:open.length,
  coveredOpenConnections:open.filter(e=>e.coverage.occurrences>0).length,
  injectedRuleFaults:faults.filter(f=>f.hits>0).length,detectedExternally:faults.filter(f=>f.failures.some(x=>x.externalDifference)).length,
  detectedIncludingRetainedState:faults.filter(f=>f.failures.length>0).length,physicalTrials:0,stockFitCertified:false}};
console.log(JSON.stringify(report,null,2));
