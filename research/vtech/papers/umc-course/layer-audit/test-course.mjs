import assert from 'node:assert/strict';
import fs from 'node:fs';
import {compileMarbleCToMarbly,compileMarblyToUMC,compileUMCToVTech,compileVTechGeometry,runMarbly,runUMC,runVTech,compareMarblyUMC,compareUMCVTech,schedules,topology} from '../engine/vertical-slices/harness.mjs';
import {nativeEventPath} from '../engine/room-topology.mjs';
import {checkTemplate,makeChecker} from '../receipt-extension/traversal-checker.mjs';
import {evaluate} from '../source_reference.mjs';
import {checkGlobal} from './global-checker.mjs';
const ids=['bit','loop','not','and','or','nand','if','adder','jump','inc','decjz'];
const rows=[],cache=new Map();
let first,firstCrossing,sourceCases=0,marblyOnlyCases=0;
for(const id of ids){
 const lesson=(await import('../lessons/'+id+'.mjs')).default;
 const sum={id,inputCases:0,nativeSchedules:0,idealCrossings:0,nativeContacts:0,localSegments:0,localEntrySegments:0,globalSegments:0,endingDebt:0,chargedContacts:0,checkpointComparisons:0};
 for(const input of lesson.inputs){
  const source=lesson.source?.(input);
  const m=source?compileMarbleCToMarbly(source,lesson.arch):{schema:'marbly-bit-isa/v1',architecture:lesson.arch,assembly:lesson.assembly,initialData:input[0],variables:{x:{offset:0,width:1}}};
  const a=runMarbly(m),u=compileMarblyToUMC(m),i=runUMC(u,{limit:1000000}),v=compileUMCToVTech(u);
  assert.equal(a.final.data,lesson.expected(input));
  if(source){
   const ref=evaluate(source);
   assert.equal(Object.entries(m.variables).reduce((acc,[name,d])=>acc+ref[name]*2**d.offset,0),a.final.data);
   sourceCases++;
  }else marblyOnlyCases++;
  compareMarblyUMC(m,a,u,i);
  const hash=JSON.stringify([topology(u).wireSha256,v.entry,v.entries]);
  if(!cache.has(hash)){
   const {layout,gate}=compileVTechGeometry(v);
   assert.equal(gate.physicalReady,false);assert.equal(gate.staticStockFitReady,false);
   const g=checkGlobal(v,layout),local=checkTemplate(layout.room);
   cache.set(hash,{layout,gate,g,local});
  }
  const {layout,g,local}=cache.get(hash);
  sum.inputCases++;sum.idealCrossings+=i.events.length;
  if(!first)first={v,layout,g,local};
  for(const schedule of schedules){
   const c=makeChecker(v,layout.room);
   let entry=v.entry,globalSegments=g.launcher.length,entrySegments=0;
   const native=runVTech(v,schedule,{limit:1000000,observer:{
    contact(e){c.contact(e,nativeEventPath(layout.room,e));},
    crossing(e){
     assert.equal(e.site,entry>>1);
     assert.equal(e.entrance,entry&1?'L':'S');
     const ingress=entry&1?local.traverse('L.out','B.in'):local.traverse('S.out','D.in');
     entrySegments+=ingress.length;
     c.crossing(e);
     const reported=layout.global.chain(e.site,e.out);
     globalSegments+=g.checkReported(e.site,e.out,reported);
     if(!firstCrossing)firstCrossing={site:e.site,out:e.out,path:reported.slice()};
     entry=e.next;
    },receipt(){return {};}
   }});
   compareUMCVTech(i,native);
   const p=c.finish(native);sum.nativeSchedules++;sum.nativeContacts+=p.contacts;
   sum.localSegments+=p.transport;sum.localEntrySegments+=entrySegments;
   sum.globalSegments+=globalSegments;sum.endingDebt+=p.debt;sum.chargedContacts+=p.baseCost;sum.checkpointComparisons+=native.boundaries.length;
  }
 }
 rows.push(sum);console.log(id,JSON.stringify(sum));
}
const {v,layout}=first;
const defects=[];
function reject(label,modify,pattern){
 const global={...layout.global,srcX:layout.global.srcX.slice(),dstX:layout.global.dstX.slice(),routeForSource:layout.global.routeForSource.slice(),continuation:layout.global.continuation.slice()};
 modify(global);
 assert.throws(()=>checkGlobal(v,{...layout,global}),pattern);defects.push(label);
}
reject('duplicate route source assignment',g=>g.routeForSource[0]=g.routeForSource[1]);
reject('wrong source socket',g=>g.srcX[0]++);
reject('wrong destination socket',g=>g.dstX[0]++);
reject('merge continuation points to original source',g=>g.continuation[0]=0);
reject('merge inlet aliased',g=>{const r=g.continuation.findIndex(x=>x>=0);const t=g.continuation.findIndex((x,i)=>x===g.continuation[r]&&r!==i);g.dstX[r]=g.dstX[t];});
reject('well-formed inlet counts but cyclic merge',g=>{
 const sourceN=3*g.n+1,r=g.continuation.findIndex(x=>x===sourceN),q=g.routeForSource[sourceN];
 assert.ok(r>=0&&q!==r);
 // Swap targets (not sources), preserving all local in-degree counts.
 [g.dstX[r],g.dstX[q]]=[g.dstX[q],g.dstX[r]];
 [g.continuation[r],g.continuation[q]]=[g.continuation[q],g.continuation[r]];
},/merge cycle/);
reject('well-formed unique endpoints but swapped final destinations',g=>{
 const a=g.continuation.findIndex(x=>x===-1),b=g.continuation.findIndex((x,i)=>x===-1&&i!==a);
 assert.ok(a>=0&&b>=0);[g.dstX[a],g.dstX[b]]=[g.dstX[b],g.dstX[a]];
},/wrong completed global destination/);
const broken={...layout.room,routes:layout.room.routes.map(q=>q.from==='S.out'?{...q,to:'B.in'}:q)};
assert.throws(()=>checkTemplate(broken).traverse('S.out','D.in'));defects.push('broken local entry');
const {site,out,path}=firstCrossing;assert.throws(()=>first.g.checkReported(site,out,path.slice(1)),/reported global chain differs/);defects.push('truncated reported global path at actual crossing');
const total=Object.fromEntries(Object.keys(rows[0]).filter(k=>k!=='id').map(k=>[k,rows.reduce((s,r)=>s+r[k],0)]));
assert.equal(total.nativeContacts+total.endingDebt,total.chargedContacts);
const result={scope:'finite course bit-ISA cases and conditional VTech-Net/route graph; not physical qualification or general compiler theorem',sourceCases,marblyOnlyCases,distinctLayouts:cache.size,total,defects,rows};
fs.writeFileSync(new URL('./course-audit.json',import.meta.url),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify({...result,rows:undefined},null,2));
