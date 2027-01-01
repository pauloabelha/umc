/* Height-only relaxation. All relative heights come from the installed board.
   This is not a certification of rolling, capture, or physical fit. */
import assert from 'node:assert/strict';
import {buildRF} from '../rf-physics/board.mjs';
import {liftPlan,cycleLiftBound} from '../../../../../src/mechanics/height-plan.js';
import {serial,additive} from '../../../../../src/mechanics/transport.js';
import {screen} from '../connected/geometry.mjs';
import {clearance} from '../loop/clearance.mjs';
const opts={baseY:.37,yOffset:-.37,joinHeight:-.18,branchLead:.49,blindLead:.35};
function routes(r){
 return r.links.filter(l=>l.from).map(l=>{
  const [f,t]=[l.exp.parts[0],l.exp.parts.at(-1)];
  const a=l.exp.circuit.port(f.id,'in').position,b=l.exp.circuit.port(t.id,'out').position;
  const lifts=l.exp.parts.filter(p=>p.kind==='FerryElevator');
  return {id:l.id,from:l.from,to:l.to,delta:b[1]-a[1],startHeight:a[1],endHeight:b[1],lifts:lifts.map(w=>l.exp.circuit.port(w.id,'out').position[1]-l.exp.circuit.port(w.id,'in').position[1])};
 });
}
const before=await buildRF(0),after=await buildRF(0,opts);
let proof;
try{
 const b=routes(before),a=routes(after);
 const cycle='wire-J-out wire-X-1 wire-Y-Lexit'.split(' ');
 const sum=rs=>rs.filter(r=>cycle.includes(r.id)).reduce((x,r)=>x+r.delta,0);
 const gain=b.flatMap(r=>r.lifts)[0];
 assert(b.concat(a).flatMap(r=>r.lifts).every(x=>Math.abs(x-gain)<1e-9));
 assert(Math.abs(sum(b)-sum(a))<1e-9);
 // Rigid translation of a component adds a vertex potential; telescoping
 // cancels across the directed cycle. A lift raises at most gain metres.
 const lower=Math.ceil(sum(b)/gain-1e-9);
 const count=rs=>rs.reduce((n,r)=>n+r.lifts.length,0);
 assert.equal(lower,6);assert.equal(count(b),9);assert.equal(count(a),lower);
 const edges=b.map(r=>({id:r.id,from:{component:r.from.split('.')[0],height:r.startHeight},to:{component:r.to.split('.')[0],height:r.endHeight},minDrop:r.id==='wire-Y-Lexit'?0:.005,powered:r.id!=='wire-Y-Lexit'}));
 const planning=liftPlan(edges,{X:.37,Y:0,J:.17},{liftHeight:gain});
 const bound=cycleLiftBound(cycle.map(id=>edges.find(e=>e.id===id)),{liftHeight:gain});
 assert.equal(planning.total,lower);assert(planning.feasible);assert.equal(bound.lifts,lower);
 const increasedReserve=liftPlan(edges,{X:.4,Y:0,J:.2025},{liftHeight:gain,reserve:.05});
 assert.equal(increasedReserve.total,lower);assert(increasedReserve.feasible);
 assert(increasedReserve.minSlack>.05);
 proof={opts,before:b,after:a,cycleHeightRise:sum(b),wheelGain:gain,heightOnlyLowerBound:lower,beforeCount:count(b),afterCount:count(a),planning,bound,increasedReserve};
}finally{before.dispose();after.dispose()}
const geometry=[];
for(let word=0;word<4;word++){
 const r=await buildRF(word,opts);
 try{
 const parts=r.links.flatMap(l=>l.exp.parts),connections=r.links.flatMap(l=>l.exp.connections);
 const hits=clearance({bodies:r.links.flatMap(l=>l.exp.bodies),connections});
 const s=await screen(word,opts,buildRF);
 assert.equal(hits.length,0);assert.equal(s.hits.filter(x=>!x.adjacent).length,0);
 geometry.push({word,parts:parts.length,designHits:hits.length,nonadjacent:0,adjacent:s.hits.length});
 }finally{r.dispose()}
}
// An uphill prefix cannot be paid by a later downhill segment.
const combined=serial([-4,10,-9].map(gain=>additive({gain})));
assert.equal(combined.gain,-3);assert.equal(combined.min,4);
console.log(JSON.stringify({proof,geometry,example:{gain:combined.gain,min:combined.min}},null,2));
