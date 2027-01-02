import assert from 'node:assert/strict';
import {rfDecjz} from '../../booklet/library/rf-bit.mjs';
import {initPhysics} from '../../m56/physics.mjs';
import {createWorld} from '../../booklet/shared-physics/components.mjs';
import {clearance} from '../../booklet/loop/clearance.mjs';
import {mountedSurfaces,sourceOverhang} from './surface.mjs';
import {forward} from './candidate.mjs';
const parent=rfDecjz('0010');
assert(parent.wires.some(w=>w.from==='A.R0'&&w.to==='B.READ'));
await initPhysics();
const world=createWorld();
try{
 const a=await parent.children[0].mountInto(world,{origin:[0,0,0]});
 const b=await parent.children[1].mountInto(world,{origin:[8,-.30,0]});
 const s=a.frames.R0,t=b.frames.READ,mounted=mountedSurfaces(world,[a,b]);
 const {overhang,source}=sourceOverhang(mounted,s,'A/Y/S0/far');
 const results=[];
 for(const radius of [.09,.135,.18])for(const lead of [.18,.30,.42,.54])for(const relief of [0,overhang+.00001]){
   const parameters={lead,radius,relief,firstDrop:.025,lastDrop:.025};
   const c=forward(s,t,parameters);
   const hits=clearance({bodies:[...mounted,...c.bodies()],connections:c.connections});
   results.push({parameters,hits});
 }
 console.log(JSON.stringify({source:s,target:t,overhang,collider:source.id,results},null,2));
}finally{world.free()}
