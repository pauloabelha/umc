// A previously omitted visual-only motor housing must not be attached as
// geometry without checking it. Audit its exact declared model transform.
import {makeCollectorAdder} from './collector-adder-machine.mjs';
import {partProjection} from './bound-scene.mjs';
import {ferry} from '../../../src/components/ferry.js';
import {yawVector,yawRotation,multiply,add} from '../../../src/geometry/transforms.js';
const a=makeCollectorAdder(0,0).assembly,parts=a.scene(),occ=new Map();
for(const p of parts)for(const [k,v] of partProjection(p,{unit:.03}).cells){const old=occ.get(k)??[];old.push(p.id);occ.set(k,old);}
const mates=new Set(a.manifest.wires.flatMap(w=>[w.from.component+'/'+w.to.component,w.to.component+'/'+w.from.component]));
const collisions=[],seams=[],housings=[];
for(const p of parts.filter(p=>p.name==='FerryElevator')){
 const local=ferry().physical(p.id).visuals.find(v=>v.kind==='motor-base');
 const frame={...local,position:add(yawVector(local.position,p.yaw),p.position),rotation:multiply(yawRotation(p.yaw),local.rotation)};
 const geometry=[{id:p.id+'/housing-model',position:frame.position,rotation:frame.rotation,shape:{kind:'box',size:frame.size},color:'#e8bc28'}];
 const projected=partProjection({...p,geometry},{unit:.03});housings.push({id:p.id,cells:projected.cells.size});
 for(const [k,v] of projected.cells)for(const owner of occ.get(k)??[])if(owner!==p.id){
  const record={housing:p.id,other:owner,cell:[v.x,v.y,v.z]};
  (mates.has(p.id+'/'+owner)?seams:collisions).push(record);
 }
}
console.log(JSON.stringify({housings:housings.length,nonmatingSharedCells:collisions.length,matedSharedCells:seams.length,nonmatingPairs:[...new Set(collisions.map(c=>c.housing+'/'+c.other))],qualification:'visual-only housing proxy, not stock; do not silently render or claim collision free'},null,2));
