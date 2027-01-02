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
      assert.deepEqual(m.frames.READ.position,m.ports.READ);
      for(const port of [...child.inputs,...child.outputs]){
        assert(m.frames[port],port+' lacks a candidate physical frame');
        assert.deepEqual(m.frames[port].position,m.ports[port]);
      }
      assert(m.frames.FLIP.normal[0]<-.99);
      for(const port of ['R0','R1','Done'])assert(m.frames[port].normal[2]>.99);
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
  assert.deepEqual(logical.portFrames(),{in:null,out:null});
  await assert.rejects(()=>logical.mountInto({}),/No shared-world mount/);
  const wrong=Component.leaf({...spec, mount:async()=>({component:logical,ports:{in:[0,0,0]}})});
  await assert.rejects(()=>wrong.mountInto({}),/Missing mounted socket fixture.out/);
  assert.throws(()=>Component.leaf({...spec,mount:42}),/Invalid mount/);
  const abstract=Component.unplace(Component.leaf({...spec,mount:async()=>({component:logical,ports:{in:[0,0,0],out:[1,0,0]}})}));
  assert(!abstract.describe().capabilities.mount);
  assert(rfBit().describe().capabilities.mount);
});

test('Known frames cannot be fabricated from points, malformed or contradicted',async()=>{
  const inFrame={direction:'input',position:[0,0,0],normal:[-1,0,0],up:[0,1,0]};
  const outFrame={direction:'output',position:[1,0,0],normal:[1,0,0],up:[0,1,0]};
  const spec={id:'observed',inputs:['in'],outputs:['out'],receive({token,value,held}){return {value,held,emitted:[token],output:'out'}}};
  const physical=Component.leaf({...spec,frames:{in:inFrame,out:outFrame}});
  assert.deepEqual(physical.portFrames(),{in:inFrame,out:outFrame});
  const bad=Component.leaf({...spec,frames:{in:{...inFrame,normal:[-2,0,0]}}});
  assert.throws(()=>bad.portFrames(),/Non-unit port axis/);
  const contradiction=Component.leaf({...spec,mount:async()=>({component:physical,ports:{in:[0,0,0],out:[2,0,0]}})});
  await assert.rejects(()=>contradiction.mountInto({}),/Mounted point contradicts frame/);
});

test('Frame declarations propagate through intermediate aliases without inventing missing leaves',()=>{
  const leaf=Component.leaf({id:'leaf',inputs:['in'],outputs:['out'],receive({token,value,held}){return {value,held,emitted:[token],output:'out'}}});
  const inFrame={direction:'input',position:[0,0,0],normal:[-1,0,0],up:[0,1,0]};
  const intermediate=Component.compose({id:'inner',children:[leaf],inputs:['in'],outputs:['out'],frames:{in:inFrame},
    wires:[{from:'inner.in',to:'leaf.in'},{from:'leaf.out',to:'inner.out'}]});
  const spec={id:'outer',children:[intermediate],inputs:['in'],outputs:['out'],
    wires:[{from:'outer.in',to:'inner.in'},{from:'inner.out',to:'outer.out'}]};
  assert.deepEqual(Component.compose(spec).portFrames(),{in:inFrame,out:null});
  const inconsistent=Component.compose({...spec,frames:{in:{...inFrame,position:[1,0,0]}}});
  assert.throws(()=>inconsistent.portFrames(),/Declared alias frame disagrees/);
});

test('Recursive terminal aliases resolve the same socket rather than crossing internal wires',async()=>{
  const {rfCore}=await import('../research/vtech/lab/booklet/rf-physics/board.mjs');
  const {scopedTerminalPorts}=await import('../research/vtech/lab/booklet/connected/board.mjs');
  const guard=rfDecjz('0000');
  const installed=Component.compose({...guard,children:[rfCore(0,'A'),rfCore(0,'B'),guard.children[2]]});
  const path=installed.portPath('Zero');
  assert(Object.isFrozen(path)&&path.every(Object.isFrozen));
  assert.deepEqual(path.map(({node,port})=>node.id+'.'+port),[
    'Guard.Zero','B.R0','B/Y.0','B/Y/S0.control','B/Y/S0/far.out'
  ]);
  const terminals=scopedTerminalPorts(installed);
  assert.equal(terminals.get('B/Y/S0.control'),'Zero');
  assert.equal(terminals.get('A/X/C.exit'),'Decremented');
  assert(!terminals.has('A/Y/S0.control')); // A.R0 continues to B.READ.
  assert(!terminals.has('B/X/C.exit'));     // B.Done continues to the merge.
  assert.throws(()=>installed.portPath('missing'),/Unknown port/);
});

test('Repeated local leaf IDs are valid boundary occurrences, not ambiguous terminals',async()=>{
  const {scopedTerminalPorts}=await import('../research/vtech/lab/booklet/connected/board.mjs');
  const leaf=Component.leaf({id:'leaf',inputs:['in'],outputs:['out'],receive({token,value,held}){
    return {value,held,emitted:[token],output:'out'};
  }});
  const branch=id=>Component.compose({id,children:[leaf],inputs:['in'],outputs:['out'],wires:[
    {from:id+'.in',to:'leaf.in'},{from:'leaf.out',to:id+'.out'}
  ]});
  const root=Component.compose({id:'root',children:[branch('A'),branch('B')],inputs:['a','b'],outputs:['P','Q'],wires:[
    {from:'root.a',to:'A.in'},{from:'root.b',to:'B.in'},
    {from:'A.out',to:'root.P'},{from:'B.out',to:'root.Q'}
  ]});
  const terminalMap=node=>new Map(node.boundaryAliases().map(({path,port,external})=>[JSON.stringify([path,port]),external]));
  const terminals=terminalMap(root);
  assert.equal(terminals.size,6);
  assert.equal(terminalMap(leaf).get(JSON.stringify([['leaf'],'out'])),'out');
  assert.deepEqual(root.boundaryAliases('inputs').map(({external,path,port})=>[external,path,port]),[
    ['a',['root'],'a'],['a',['root','A'],'in'],['a',['root','A','leaf'],'in'],
    ['b',['root'],'b'],['b',['root','B'],'in'],['b',['root','B','leaf'],'in']
  ]);
  assert.equal(terminals.get(JSON.stringify([['root','A','leaf'],'out'])),'P');
  assert.equal(terminals.get(JSON.stringify([['root','B','leaf'],'out'])),'Q');
  assert.notDeepEqual(root.compile().outputs.P,root.compile().outputs.Q);
  assert.throws(()=>scopedTerminalPorts(root),/Physical observer requires globally scoped IDs: leaf/);
  // One of the duplicate names is now an internal crossing, not a terminal.
  // A name-only observer would silently mistake it for the other leaf.
  const serial=Component.compose({id:'serial',children:[branch('A'),branch('B')],inputs:['in'],outputs:['out'],wires:[
    {from:'serial.in',to:'A.in'},{from:'A.out',to:'B.in'},{from:'B.out',to:'serial.out'}
  ]});
  assert(!terminalMap(serial).has(JSON.stringify([['serial','A','leaf'],'out'])));
  assert.equal(terminalMap(serial).get(JSON.stringify([['serial','B','leaf'],'out'])),'out');
  assert.throws(()=>scopedTerminalPorts(serial),/Physical observer requires globally scoped IDs: leaf/);
});
