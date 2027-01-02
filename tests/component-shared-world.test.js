import test from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {rfBit,rfDecjz} from '../research/vtech/lab/booklet/library/rf-bit.mjs';
import {initPhysics} from '../research/vtech/lab/m56/physics.mjs';
import {createWorld} from '../research/vtech/lab/booklet/shared-physics/components.mjs';
import {checkInventory} from '../research/vtech/lab/booklet/connected/contract.mjs';

test('A parent can mount both RF children in one world without duplicate physical identities',async()=>{
  const guard=rfDecjz('0110');
  await initPhysics();
  const world=createWorld();
  try{
    const candidates=guard.children.filter(child=>child.describe().capabilities.mount);
    assert.equal(candidates.length,2); // Parent has two fitted RF children and an unplaced merge.
    assert(!guard.describe().capabilities.mount);
    const placed=[];
    for(const [i,child] of candidates.entries()){
      const m=await child.mountInto(world,{origin:[i*8,0,0]});
      checkInventory(m);
      assert(Object.isFrozen(m.ports)&&Object.values(m.ports).every(Object.isFrozen));
      assert(!m.component.describe().capabilities.mount,'An installed projection must not silently reinstall');
      assert.equal(m.component.compile().leaves.length,126);
      placed.push(m);
    }
    const leaves=placed.flatMap(p=>p.component.compile().leaves.map(({node})=>node.id));
    assert.equal(leaves.length,252);
    assert.equal(new Set(leaves).size,leaves.length);
    for(const name of candidates[0].inputs.concat(candidates[0].outputs)){
      const a=placed[0].ports[name], b=placed[1].ports[name];
      assert(Math.abs(b[0]-a[0]-8)<1e-9);
      assert(Math.abs(b[1]-a[1])<1e-9 && Math.abs(b[2]-a[2])<1e-9);
    }
    for(const m of placed)for(const {exp} of m.links){
      const owners=new Set(exp.parts.map(p=>p.id));
      assert(exp.bodies.every(b=>owners.has(b.owner)));
    }
    // No claim about connecting those ports or executing the whole Guard.
  }finally{world.free()}
});
test('The mount capability validates interface and actual finite socket coordinates',async()=>{
  const spec={id:'fixture',inputs:['in'],outputs:['out'],receive({token,value,held}){return {value,held,emitted:[token],output:'out'}}};
  const logical=Component.leaf(spec);
  assert(!logical.describe().capabilities.mount);
  await assert.rejects(()=>logical.mountInto({}),/No shared-world mount/);
  const wrong=Component.leaf({...spec, mount:async()=>({component:logical,ports:{in:[0,0,0]}})});
  await assert.rejects(()=>wrong.mountInto({}),/Missing mounted socket fixture.out/);
  assert.throws(()=>Component.leaf({...spec,mount:42}),/Invalid mount/);
  const abstract=Component.unplace(Component.leaf({...spec,mount:async()=>({component:logical,ports:{in:[0,0,0],out:[1,0,0]}})}));
  assert(!abstract.describe().capabilities.mount);
  assert(rfBit().describe().capabilities.mount);
});
