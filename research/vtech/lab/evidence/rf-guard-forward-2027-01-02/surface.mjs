import assert from 'node:assert/strict';
import {contactSurface} from '../../booklet/joint-room/screen.mjs';
import {triangles} from '../../booklet/loop/clearance.mjs';
export function mountedSurfaces(world,placements){
 world.propagateModifiedBodyPositionsToColliders();
 const labels=new Map(placements.flatMap(p=>p.rooms.flatMap(r=>
   r.station.sorters.flatMap(s=>[...s.colliders].map(([h,name])=>[h,r.id+'/'+name])))));
 const mounted=[];
 world.forEachCollider(c=>{
   if(c.isSensor())return;
   const label=labels.get(c.handle),body=contactSurface(c,(label??'mounted')+'#'+mounted.length,'mounted-children');
   mounted.push(body);
 });
 return mounted;
}
export function sourceOverhang(mounted,frame,label){
 const center=mounted.filter(b=>b.id.startsWith(label+'#')&&Math.abs(b.position[0]-frame.position[0])<1e-6);
 assert(center.length>0);
 const source=center.reduce((best,b)=>triangles(best).bounds.max.z>triangles(b).bounds.max.z?best:b);
 const overhang=triangles(source).bounds.max.z-frame.position[2];
 assert(overhang>0&&overhang<.001);
 return {source,overhang};
}
