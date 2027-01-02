import assert from 'node:assert/strict';
import {rfDecjz} from '../../booklet/library/rf-bit.mjs';
import {initPhysics} from '../../m56/physics.mjs';
import {createWorld} from '../../booklet/shared-physics/components.mjs';
import {surfaces} from './surface.mjs';
import {clearance} from '../../booklet/loop/clearance.mjs';
import {candidate} from './candidate.mjs';
const parent=rfDecjz('0110'), child=parent.children[1];
assert(parent.wires.some(w=>w.from==='B.R1'&&w.to==='B.FLIP'));
await initPhysics();
const world=createWorld();
try{
 const b=await child.mountInto(world,{origin:[8,-.30,0]});
 const s=b.frames.R1,t=b.frames.FLIP;
 const {mounted,source:mountedSource,overhang:sourceOverhang}=surfaces(world,b);
 // Geometric candidate family, not an optimization of coefficients.
 // +Z from source, west/−X, south/−Z, east/+X to target.
 const results=[];
 for(const lead of [.12,.24,.36,.60,.90,1.20])for(const west of [.30,.60,.90])for(const relief of [0,sourceOverhang+.00001]){
  const {c,count,drop}=candidate(s,t,{lead,west,relief});
  const bodies=c.bodies(), hits=clearance({bodies:[...mounted,...bodies],connections:c.connections});
  const inter=hits.filter(h=>!h.a.startsWith('B-return-')||!h.b.startsWith('B-return-'));
  const internal=hits.filter(h=>!inter.includes(h));
  results.push({lead,west,relief,lifts:count,drop,parts:c.instances.length,mounted:mounted.length,externalInterferences:inter.length,internalInterferences:internal.length,external:inter,internal});
 }
 console.log(JSON.stringify({source:s,target:t,mountedSource,sourceOverhang,results},null,2));
}finally{world.free()}
