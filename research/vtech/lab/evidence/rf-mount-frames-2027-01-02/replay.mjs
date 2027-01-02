import assert from 'node:assert/strict';
import {rfDecjz} from '../../booklet/library/rf-bit.mjs';
import {initPhysics} from '../../m56/physics.mjs';
import {createWorld} from '../../booklet/shared-physics/components.mjs';
import {checkInventory} from '../../booklet/connected/contract.mjs';
const parent=rfDecjz('0110');
await initPhysics();const world=createWorld();
try{
  const children=[];
  for(const [i,child] of parent.children.filter(c=>c.describe().capabilities.mount).entries()){
    const p=await child.mountInto(world,{origin:[i*8,0,0]});
    checkInventory(p);
    const frames=p.frames;
    for(const port of [...child.inputs,...child.outputs]){
      assert(frames[port]);assert.deepEqual(frames[port].position,p.ports[port]);
    }
    children.push({id:child.id,frames,leaves:p.component.compile().leaves.length});
  }
  console.log(JSON.stringify({children,parentMount:parent.describe().capabilities.mount},null,2));
}finally{world.free()}
