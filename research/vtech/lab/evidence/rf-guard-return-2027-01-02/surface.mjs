import assert from 'node:assert/strict';
import {contactSurface} from '../../booklet/joint-room/screen.mjs';
import {triangles} from '../../booklet/loop/clearance.mjs';
// R1 is the far receiver of the mounted occurrence B/Y/S1. Identify
// that actual collider by the installer's label, not by enumeration order.
export function surfaces(world, placement){
  world.propagateModifiedBodyPositionsToColliders();
  const labels=new Map(placement.rooms.flatMap(r=>
    r.station.sorters.flatMap(s=>[...s.colliders].map(([h,name])=>[h,r.id+'/'+name]))));
  const mounted=[],far=[];
  world.forEachCollider(c=>{
    if(c.isSensor())return;
    const label=labels.get(c.handle),body=contactSurface(c,(label??'B-mounted')+'#'+mounted.length,'B');
    mounted.push(body);
    if(label==='B/Y/S1/far')far.push(body);
  });
  // The centerline floor of the last segment, not its wall overhang.
  const center=far.filter(b=>Math.abs(b.position[0]-placement.frames.R1.position[0])<1e-6);
  assert(center.length>0);
  const source=center.reduce((best,b)=>triangles(best).bounds.max.z>triangles(b).bounds.max.z?best:b);
  const overhang=triangles(source).bounds.max.z-placement.frames.R1.position[2];
  assert(overhang>0&&overhang<.001);
  return {mounted,source,overhang};
}
