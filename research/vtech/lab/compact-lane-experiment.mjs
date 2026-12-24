// Conditional centreline-only optimization on the SAME lowered topology.
// No change to primitive behavior, passive merger graph or source program.
import {lowerToLattice} from './vtech-layout.mjs';
export function orderCM(plan){
 const ids=plan.modules.map(m=>m.id),idIndex=new Map(ids.map((id,i)=>[id,i])),adj=ids.map(()=>new Set());
 for(const r of plan.routes){const a=idIndex.get(plan.ports[r.from].module),b=idIndex.get(plan.ports[r.to].module);if(a!==b){adj[a].add(b);adj[b].add(a);}}
 const seen=new Uint8Array(ids.length),result=[];
 const byDegree=(a,b)=>adj[a].size-adj[b].size||a-b;
 for(const root of [...ids.keys()].sort(byDegree)){if(seen[root])continue;const queue=[root];seen[root]=1;for(let i=0;i<queue.length;i++){const v=queue[i];result.push(ids[v]);for(const w of [...adj[v]].sort(byDegree))if(!seen[w]){seen[w]=1;queue.push(w);}}}
 return result.reverse();
}
export function compactLanes(cpu,{order='original',reuse=true}={}){
 const p=lowerToLattice(cpu),byId=new Map(p.modules.map(m=>[m.id,m])),ids=order==='rcm'?orderCM(p):p.modules.map(m=>m.id);
 let width=0;for(const id of ids){const m=byId.get(id),start=width;for(const pid of [...m.inputs,...m.outputs]){p.ports[pid].cell=[width,0,0];width+=4;}m.reservedInterface={xMin:start-1,xMax:width-3,yMax:0,zMax:0};width+=4;}
 const intervals=p.routes.map(r=>{const a=p.ports[r.from].cell[0],b=p.ports[r.to].cell[0];return {id:r.id,a,b,lo:Math.min(a,b),hi:Math.max(a,b)};});
 const ends=[],lanes=new Int32Array(intervals.length);
 // First-fit coloring of closed x intervals, with 4-cell endpoint spacing.
 // Reuse a lane only for disjoint intervals; all shaft x's remain unique.
 for(const e of [...intervals].sort((a,b)=>a.lo-b.lo||a.id-b.id)){
  let k=reuse?ends.findIndex(end=>end+4<=e.lo):-1;if(k<0){k=ends.length;ends.push(e.hi);}else ends[k]=e.hi;lanes[e.id]=4*(k+1);
 }
 const depth=4*ends.length,maxSpan= Math.max(...intervals.map(e=>e.hi-e.lo)),H=2*depth+maxSpan+8;
 let ascent=0,descent=0,ramp=0;
 for(const e of intervals){const z=lanes[e.id],dx=e.hi-e.lo,high=H-z,mid=high-1,end=mid-dx,low=z+4;
  ascent+=H;descent+=1+end-low+4;ramp+=2*z+dx;
  const r=p.routes[e.id];r.lane=z;r.segments=[
   {kind:'powered-up',from:[e.a,0,0],to:[e.a,H,0],steps:H},
   {kind:'descending-ramp',from:[e.a,H,0],to:[e.a,high,z],steps:z},
   {kind:'gravity-down',from:[e.a,high,z],to:[e.a,mid,z],steps:1},
   {kind:'descending-ramp',from:[e.a,mid,z],to:[e.b,end,z],steps:dx},
   {kind:'gravity-down',from:[e.b,end,z],to:[e.b,low,z],steps:end-low},
   {kind:'descending-ramp',from:[e.b,low,z],to:[e.b,4,0],steps:z},
   {kind:'gravity-down',from:[e.b,4,0],to:[e.b,0,0],steps:4}
  ];
 }
 p.strategy='experimental-reused-depth-lanes';p.stats={...p.stats,bounds:[width,H+1,depth+1],lanes:ends.length,maxSpan,poweredAscentCellSteps:ascent,gravityDescentCellSteps:descent,descendingRampCellSteps:ramp};p.physicalReady=false;
 return p;
}
// Independent exact segment-intersection test. Unit or diagonal integer
// segment directions reduce to a 2×2 system (or collinearity).
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
function segment(s,id){return {id,from:s.from,to:s.to,n:s.steps,d:s.from.map((v,i)=>Math.sign(s.to[i]-v)),min:s.from.map((v,i)=>Math.min(v,s.to[i])),max:s.from.map((v,i)=>Math.max(v,s.to[i]))};}
export function segmentsIntersect(a,b){return intersects(segment(a,0),segment(b,1));}
function intersects(a,b){
 for(let i=0;i<3;i++)if(a.max[i]<b.min[i]||b.max[i]<a.min[i])return false;
 const w=b.from.map((v,i)=>v-a.from[i]),c=cross(a.d,b.d),den=dot(c,c);
 if(den===0){
  if(a.n===0)return b.d.every((v,i)=>!v?w[i]===0:true)&&cross(w,b.d).every(v=>v===0);
  if(b.n===0)return cross(w,a.d).every(v=>v===0);
  return cross(w,a.d).every(v=>v===0); // overlapping AABBs + collinear
 }
 if(dot(w,c)!==0)return false;
 const t=dot(cross(w,b.d),c),u=dot(cross(w,a.d),c);
 // Check geometric (continuous centreline) intersections, not only lattice points.
 return t>=0&&t<=a.n*den&&u>=0&&u<=b.n*den;
}
export function verifyCompactPlan(p,cpu,{pairwise=false}={}){
 const byId=new Map(p.modules.map(m=>[m.id,m])),from=new Map(),used=new Set(),xs=new Set(),laneIntervals=new Map();
 for(const port of Object.values(p.ports)){const [x,y,z]=port.cell;if(!Number.isSafeInteger(x)||y!==0||z!==0||xs.has(x))throw Error('Nonunique shaft');xs.add(x);}
 const H=p.stats.bounds[1]-1;
 for(const r of p.routes){
  const f=p.ports[r.from],t=p.ports[r.to],a=f?.cell[0],b=t?.cell[0],z=r.lane,s=r.segments,high=H-z,mid=high-1,end=mid-Math.abs(a-b),low=z+4;
  if(f?.direction!=='output'||t?.direction!=='input'||used.has(r.from)||used.has(r.to))throw Error('Port not uniquely connected');used.add(r.from);used.add(r.to);from.set(r.from,r.to);
  if(z<=0||z%4||z>=p.stats.bounds[2]||end<=low)throw Error('Invalid depth lane');
  const pts=[[a,0,0],[a,H,0],[a,high,z],[a,mid,z],[b,end,z],[b,low,z],[b,4,0],[b,0,0]];
  if(s.length!==7)throw Error('Missing segment');
  for(let j=0;j<7;j++){if(s[j].from.some((v,i)=>v!==pts[j][i])||s[j].to.some((v,i)=>v!==pts[j+1][i])||s[j].steps!==Math.max(...pts[j].map((v,i)=>Math.abs(v-pts[j+1][i]))))throw Error('Segment geometry mismatch');}
  if(!laneIntervals.has(z))laneIntervals.set(z,[]);laneIntervals.get(z).push([Math.min(a,b),Math.max(a,b)]);
 }
 for(const items of laneIntervals.values()){items.sort((a,b)=>a[0]-b[0]);for(let i=1;i<items.length;i++)if(items[i-1][1]+4>items[i][0])throw Error('Overlapping reused lane intervals');}
 if(used.size!==Object.keys(p.ports).length)throw Error('Disconnected port');
 function terminalFor(start){let t=from.get(start),count=0;while(t&&byId.get(p.ports[t].module).kind==='merge'){if(++count>p.modules.length)throw Error('Merge cycle');t=from.get(byId.get(p.ports[t].module).outputs[0]);}return t;}
 const target=d=>d>=0?'s'+(d>>1)+'/i'+(d&1):'exit'+(-d)+'/i0';
 if(terminalFor('launch/o0')!==target(cpu.entries[0]))throw Error('Changed launch destination');
 for(let i=0;i<cpu.initial.length;i++)for(let j=0;j<3;j++)if(terminalFor('s'+i+'/o'+j)!==target(cpu.wire[3*i+j]))throw Error('Changed fixed destination');

 let tested=0;if(pairwise){const segs=p.routes.flatMap(r=>r.segments.map(s=>segment(s,r.id)));for(let i=0;i<segs.length;i++)for(let j=i+1;j<segs.length;j++)if(segs[i].id!==segs[j].id){tested++;if(intersects(segs[i],segs[j]))throw Error('Independent intersect '+segs[i].id+' '+segs[j].id);}}
 return {lanes:laneIntervals.size,pairwiseSegmentPairs:tested};
}
