import assert from 'node:assert/strict';
import {makeCollectorAdder} from './collector-adder-machine.mjs';
import {stockAdderQualification} from './stock-adder-qualification.mjs';
import active from './collector-source-pattern-housing-plan.json' with {type:'json'};
const cases=[
 {label:'predecessor',plan:undefined,parts:156,mates:161,gaps:109,lifts:21},
 {label:'active housing-aware candidate',plan:active,parts:250,mates:255,gaps:29,lifts:41}
];
for(const c of cases){
 const machine=makeCollectorAdder(3,5,c.plan?{plan:c.plan}:undefined),r=stockAdderQualification(machine.assembly);
 assert.equal(r.modelParts,c.parts);
 assert.equal(r.modelMates,c.mates);
 assert.equal(r.families.reduce((n,x)=>n+x.partIds.length,0),c.parts);
 assert.equal(new Set(r.families.flatMap(x=>x.partIds)).size,c.parts);
 assert.equal(r.openConnectionFamilies.length,c.gaps);
 assert.equal(r.families.find(x=>x.family==='unknown-toggle').partIds.length,7);
 assert.equal(r.families.find(x=>x.family==='M09').partIds.length,c.lifts);
 assert.equal(r.stockFitCertified,false);
 assert.equal(r.physicalTrials,0);
 const forged=makeCollectorAdder(3,5,{plan:{...machine.plan,stockFit:true,clearanceCertified:true}});
 assert.deepEqual(stockAdderQualification(forged.assembly),r);
 assert.throws(()=>stockAdderQualification({manifest:machine.assembly.manifest}),/executed BoundAssembly/);
 console.log(JSON.stringify({candidate:c.label,parts:r.modelParts,mates:r.modelMates,unresolvedPairings:r.openConnectionFamilies.length,families:r.families.map(x=>({family:x.family,instances:x.partIds.length,unresolved:x.unresolved})),stockFit:r.stockFitCertified,physicalTrials:r.physicalTrials},null,2));
}
