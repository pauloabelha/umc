import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {performance} from 'node:perf_hooks';
import {makeCPU} from './bit-cpu.mjs';
import {compactLanes} from './compact-lane-experiment.mjs';
import {packedLanes,allocateLanes} from './compact-lane-packed.mjs';
import {compactTopPlan} from './compact-top-plan.mjs';

function independentVerify(p,cpu){
 const R=p.routeN,ids=Int32Array.from({length:R},(_,i)=>i),low=i=>Math.min(p.srcX[i],p.dstX[i]),high=i=>Math.max(p.srcX[i],p.dstX[i])+4;
 const xs=new Set();let span=0;
 for(let i=0;i<R;i++){for(const x of [p.srcX[i],p.dstX[i]]){assert.ok(Number.isInteger(x)&&x>=0&&x<p.bounds[0]&&!xs.has(x));xs.add(x);}assert.ok(p.lane[i]>=4&&p.lane[i]%4===0&&p.lane[i]<p.bounds[2]);span=Math.max(span,high(i)-low(i)-4);}
 assert.equal(span,p.maxSpan);assert.equal(p.bounds[1],2*(p.bounds[2]-1)+span+9);
 ids.sort((a,b)=>p.lane[a]-p.lane[b]||low(a)-low(b)||a-b);
 for(let i=1;i<R;i++){const a=ids[i-1],b=ids[i];if(p.lane[a]===p.lane[b])assert.ok(high(a)<=low(b));}
 const starts=Int32Array.from(ids,low).sort(),ends=Int32Array.from(ids,high).sort();let j=0,best=0,cut=0;
 for(let i=0;i<R;i++){while(j<R&&ends[j]<=starts[i])j++;if(i+1-j>best){best=i+1-j;cut=starts[i];}}
 assert.equal(best,p.lanes);
 const at=new Set();for(let i=0;i<R;i++)if(low(i)<=cut&&cut<high(i)){assert.ok(!at.has(p.lane[i]));at.add(p.lane[i]);}assert.equal(at.size,best);
 // Every original switch destination and launch, not merely a random sample.
 const ts=[...new Set(cpu.wire.filter(v=>v<0))],target=d=>d>=0?d:2*p.n+ts.indexOf(d);
 for(let i=0;i<p.n;i++)for(let j=0;j<3;j++){const chain=p.chain(i,j);assert.equal(p.dstX[chain.at(-1)],p.portX(target(cpu.wire[i*3+j])));}
 let launch=3*p.n;for(let i=0;i<=p.mergerCount;i++){const r=p.routeForSource[launch];assert.ok(r>=0);if(p.continuation[r]<0){assert.equal(p.dstX[r],p.portX(target(cpu.entries[0])));break;}launch=p.continuation[r];if(i===p.mergerCount)throw Error('Launch cycle');}
 const digest=createHash('sha256');for(const a of [p.srcX,p.dstX,p.lane,p.routeForSource,p.continuation])digest.update(Buffer.from(a.buffer,a.byteOffset,a.byteLength));
 return {cut,lowerBound:best,sha256:digest.digest('hex')};
}
// Exact parity of first-fit on deterministic fixture and randomized intervals.
function slow(a,b){const end=[],lane=[];for(const i of [...a.keys()].sort((i,j)=>Math.min(a[i],b[i])-Math.min(a[j],b[j])||i-j)){const lo=Math.min(a[i],b[i]),hi=Math.max(a[i],b[i]);let k=end.findIndex(x=>x+4<=lo);if(k<0)k=end.length;end[k]=hi;lane[i]=4*(k+1);}return lane;}
let seed=12345;const rnd=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed;};
for(let k=0;k<512;k++){const a=Int32Array.from({length:1+rnd()%128},()=>rnd()%1000),b=Int32Array.from(a,()=>rnd()%1000);assert.deepEqual(Array.from(allocateLanes(a,b).lane),slow(a,b));}
console.log(JSON.stringify({allocatorParity:512,seed:12345}));
for(const slots of [2,4,8,16])for(const order of ['original','rcm']){
 const cpu=makeCPU({slots}),p=packedLanes(cpu,{order}),ref=compactLanes(cpu,{order});assert.deepEqual(p.bounds,ref.stats.bounds);
 for(const r of ref.routes){assert.equal(p.srcX[r.id],ref.ports[r.from].cell[0]);assert.equal(p.dstX[r.id],ref.ports[r.to].cell[0]);assert.equal(p.lane[r.id],r.lane);}
 console.log(JSON.stringify({slots,order,routes:p.routeN,bounds:p.bounds,...independentVerify(p,cpu)}));
}
// Negative controls on a real small plan: a duplicated shaft, a lane
// collision, and a changed full destination must not pass the independent audit.
{
 const cpu=makeCPU({slots:2});
 const plan=packedLanes(cpu);const x=plan.srcX[1];plan.srcX[1]=plan.srcX[0];assert.throws(()=>independentVerify(plan,cpu));plan.srcX[1]=x;
 let a=-1,b=-1;
 for(let i=0;i<plan.routeN&&a<0;i++)for(let j=i+1;j<plan.routeN;j++)if(plan.lane[i]!==plan.lane[j]&&Math.max(Math.min(plan.srcX[i],plan.dstX[i]),Math.min(plan.srcX[j],plan.dstX[j]))<Math.min(Math.max(plan.srcX[i],plan.dstX[i])+4,Math.max(plan.srcX[j],plan.dstX[j])+4)){a=i;b=j;break;}
 assert.ok(a>=0);const l=plan.lane[b];plan.lane[b]=plan.lane[a];assert.throws(()=>independentVerify(plan,cpu));plan.lane[b]=l;
 const k=plan.chain(0,0).at(-1),dest=plan.dstX[k];plan.dstX[k]=plan.srcX[k];assert.throws(()=>independentVerify(plan,cpu));plan.dstX[k]=dest;
 independentVerify(plan,cpu);
 console.log(JSON.stringify({negativeControls:3,restored:true}));
}
if(process.argv.includes('--game')){
 const cpu=makeCPU({dataBits:32,slots:128,strategy:'shared-alu'}),baseline=compactTopPlan(cpu);
 for(const order of ['original','rcm']){
  const t=performance.now(),p=packedLanes(cpu,{order}),ms=performance.now()-t;
  const verified=independentVerify(p,cpu);
  console.log(JSON.stringify({game:true,order,sites:p.n,routes:p.routeN,bounds:p.bounds,baseline:baseline.bounds,lanes:p.lanes,buildMs:Math.round(ms),rssMiB:Math.round(process.memoryUsage().rss/2**20),...verified}));
 }
}
