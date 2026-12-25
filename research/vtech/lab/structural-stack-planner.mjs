// Explicit finite B01/B02/P01 structural placement on the model lattice.
// Stock source shows alternating support blocks. This is an inferred mount
// datum and coarse clearance test, not a measured snap/load qualification.
import {b01Model,p01Model} from './source-b01-fixture.mjs';
import {Circuit} from '../../../src/circuit.js';
import {partProjection} from './bound-scene.mjs';
import {yawVector,add} from '../../../src/geometry/transforms.js';
const U=.06,Q=.03,eps=1e-8,near=(a,b)=>a.every((x,i)=>Math.abs(x-b[i])<eps);
const lattice=x=>{const n=Math.round(x/U);if(Math.abs(x-n*U)>eps)throw Error('Off support level/grid');return n;};
const key=(x,z)=>x+','+z;
function stackBlock(id,center,top,kind){
 // B01 and B02 are distinct estimated structural leaves. When embedded
 // below the active route, their channel is not part of the control path.
 const position=[center[0]-U/2,top,center[1]],inst=b01Model().instantiate(id,{position}),c=new Circuit([inst]);
 return {id,name:(kind==='B02'?'B02 Support — model':'B01 Support — model'),position,yaw:0,
  geometry:c.bodies().map(b=>({...b,color:kind==='B02'?'#d88a29':b.color})),
  bottom:[center[0],top-U,center[1]],top:[center[0],top,center[1]],
  evidence:{status:'source-informed-unmeasured',source:'Adventure S100 guide PDF p4 step 1-6',scope:'Alternating B01/B02 stack documented. B02 shell proxy and mount datum inferred; actual nesting and load unmeasured.'}};
}
export function planB01Supports(parts,{baseY=0}={}){
 const active=parts.filter(p=>p.name==='B01 Straight support — model'),columns=new Map(),supports=[],mates=[],tileNeed=new Set();
 const partIds=new Set(parts.map(p=>p.id));
 for(const p of active){
  const bottom=add(p.position,yawVector(p.evidence.mount.bottom,p.yaw)),x=lattice(bottom[0]-U/2),z=lattice(bottom[2]-U/2),n=lattice(bottom[1]-baseY);
  if(n<0)throw Error('Active B01 below base');
  const k=key(x,z);if(columns.has(k))throw Error('Multiple active B01s on one support column require explicit clearance analysis');
  columns.set(k,p.id);tileNeed.add(key(Math.floor(x/4),Math.floor(z/2)));
  let above=p.id;for(let j=0;j<n;j++){
   const id='support-'+p.id+'-'+j;if(partIds.has(id))throw Error('Duplicate support ID');partIds.add(id);
   const block=stackBlock(id,[bottom[0],bottom[2]],bottom[1]-j*U,j%2?'B01':'B02');supports.push(block);
   mates.push({upper:above,lower:id,datum:block.top});above=id;
  }
  const tx=Math.floor(x/4),tz=Math.floor(z/2);
  mates.push({upper:above,lower:'plate-'+tx+'-'+tz,seat:[((x%4)+4)%4,((z%2)+2)%2],datum:[bottom[0],baseY,bottom[2]]});
 }
 if(!active.length)return {supports:[],plates:[],mates:[],joins:[],modelSupportCertified:false,reason:'No B01 route blocks'};
 // Connect all required base tiles by explicit adjacent stock-sized tiles.
 // This is structural topology only, not a single fabricated ground slab.
 const tiles=new Set(),joins=[];const root=[...tileNeed][0].split(',').map(Number);tiles.add(key(...root));
 for(const k of tileNeed){const target=k.split(',').map(Number);let p=[...root];for(const i of [0,1])while(p[i]!==target[i]){const next=[...p];next[i]+=Math.sign(target[i]-p[i]);const nk=key(...next);if(!tiles.has(nk)){tiles.add(nk);joins.push({a:'plate-'+p[0]+'-'+p[1],b:'plate-'+next[0]+'-'+next[1]});}p=next;}}
 const plates=[...tiles].map(k=>{const [x,z]=k.split(',').map(Number);return p01Model('plate-'+x+'-'+z,[4*x*U,baseY,2*z*U]);});
 const all=new Map([...parts,...supports,...plates].map(p=>[p.id,p]));
 for(const m of mates){
  const a=all.get(m.upper),b=all.get(m.lower);
  const ab=a.bottom??add(a.position,yawVector(a.evidence.mount.bottom,a.yaw));
  const bt=m.seat?b.seats.find(s=>s.id.endsWith('/'+m.seat.join('/')))?.position:b.top;
  if(!bt||!near(ab,m.datum)||!near(bt,m.datum))throw Error('Nonmating support datum '+m.upper);
 }
 // Screen support bodies against actual other model solids. Report
 // shared coarse cells outside documented mating seams. Do not erase them.
 const occ=new Map(),conflicts=[];
 const seam=(a,b,v)=>mates.some(m=>(m.upper===a&&m.lower===b||m.lower===a&&m.upper===b)&&Math.max(...v.map((x,i)=>Math.abs(x*Q-m.datum[i])))<=U);
 for(const p of [...parts,...supports]){
  for(const [k,v] of partProjection(p,{unit:Q}).cells){
   const prev=occ.get(k)??[],cell=[v.x,v.y,v.z];for(const old of prev)if(old!==p.id&&(p.id.startsWith('support-')||old.startsWith('support-'))&&!seam(p.id,old,cell))conflicts.push({a:old,b:p.id,cell});
   prev.push(p.id);occ.set(k,prev);
  }
 }
 return {supports,plates,mates,joins,columns:columns.size,coarseNonmateConflicts:conflicts,modelSeatMates:mates.length,modelBaseMates:joins.length,
  stockFitCertified:false,modelSupportCertified:false,qualification:'Exact inferred mount datums and coarse support screen only; stock nesting and static load unmeasured.'};
}
