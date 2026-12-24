import assert from 'node:assert/strict';
import {makeCPU} from './bit-cpu.mjs';
import {lowerToLattice} from './vtech-layout.mjs';
import {compactTopPlan,topDensity,connectionSegments,connectionCursor} from './compact-top-plan.mjs';
for(const slots of [2,4,8]){
 const cpu=makeCPU({slots}),a=lowerToLattice(cpu),b=compactTopPlan(cpu);assert.deepEqual(b.bounds,a.stats.bounds);assert.equal(b.routeN,a.routes.length);
 for(const r of a.routes){assert.equal(b.srcX[r.id],a.ports[r.from].cell[0]);assert.equal(b.dstX[r.id],a.ports[r.to].cell[0]);}
 const byFrom=new Map(a.routes.map(r=>[r.from,r]));
 for(let i=0;i<cpu.initial.length;i++)for(let j=0;j<3;j++){let p='s'+i+'/o'+j,chain=[];while(p){const r=byFrom.get(p);chain.push(r.id);p=r.to.startsWith('merge')?r.to.split('/')[0]+'/o0':null;}assert.deepEqual(b.chain(i,j),chain);
  const s=connectionSegments(b,i,j),expected=chain.flatMap(k=>a.routes[k].segments.filter(seg=>seg.steps>0).map(seg=>({route:k,kind:seg.kind,from:seg.from,to:seg.to,steps:seg.steps})));
  assert.deepEqual(s,expected);for(const q of [0,.1,.5,.9,1]){const c=connectionCursor(s,q),e=s[c.index];assert.equal(c.route,e.route);assert.ok(c.cell.every(Number.isInteger));assert.ok(c.cell.every((v,k)=>v>=Math.min(e.from[k],e.to[k])&&v<=Math.max(e.from[k],e.to[k])));}
  assert.deepEqual(connectionCursor(s,1).cell,s.at(-1).to);}
 const d=topDensity(b,100,80);assert.ok(d.some(x=>x>0));console.log(slots,'words:',b.routeN,'exact routes, all merge chains agree');
}
const cpu=makeCPU({dataBits:32,slots:128,strategy:'shared-alu'}),p=compactTopPlan(cpu),d=topDensity(p,500,260);assert.equal(p.routeN,663040);assert.ok(d.some(x=>x>0));
const terminals=[...new Set(cpu.wire.filter(v=>v<0))];for(let i=0;i<cpu.initial.length;i++)for(let j=0;j<3;j++){const d=cpu.wire[i*3+j],target=d>=0?d:2*cpu.initial.length+terminals.indexOf(d);assert.equal(p.dstX[p.chain(i,j).at(-1)],p.portX(target));}
console.log('game:',p.routeN,'routes; extent',p.bounds.join('×'),'compact projection generated without dense cells');
