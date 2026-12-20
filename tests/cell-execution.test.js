import test from 'node:test';
import assert from 'node:assert/strict';
import { latticeComponent,placeOnLattice,CELL_SIZE } from '../src/lattice.js';
import { Circuit } from '../src/circuit.js';
import { Composition } from '../src/composition.js';
import { SemanticExecution } from '../src/simulator/semantic-execution.js';
import { tGate } from '../src/components/t-gate.js';

function track({stateful=false,invalid=false,detour=false}={}) {
  return latticeComponent({name:'Audited fixture',size:[detour?2:1,1,2],expectedDuration:2,
    initialState:stateful?0:null,
    ports:{
      in:{direction:'input',position:[.5,0,0],normal:[0,0,-1],up:[0,1,0]},
      out:{direction:'output',position:[.5,0,2],normal:[0,0,1],up:[0,1,0]}
    },
    cellPorts:{in:{cell:[0,0,0],face:'north'},out:{cell:[0,0,1],face:'south'}},
    cellRoutes:{direct:{input:'in',output:'out',stages:[
      {cell:[0,0,0],ticks:1},{cell:[0,0,1],ticks:invalid?0:3}
    ]},...(detour?{around:{input:'in',output:'out',stages:[
      {cell:[0,0,0],ticks:1},{cell:[1,0,0],ticks:1},{cell:[1,0,1],ticks:1},{cell:[0,0,1],ticks:1}
    ]}}:{})},
    semantic:({marble,state})=>({marble,output:'out',routeId:detour&&state===1?'around':'direct',state:state===null?null:state+1}),
    physical(){throw new Error('Semantic test cannot call physics');}
  });
}

test('A positive timed passage reports its actual declared cell, not an interpolated coordinate',()=>{
  const a=placeOnLattice(track(),'a',[4,2,0]), b=placeOnLattice(track(),'b',[4,2,2]);
  const c=new Circuit([a,b],{cellSize:CELL_SIZE,speed:2,scale:.25,
    connections:[{from:{component:'a',port:'out'},to:{component:'b',port:'in'}}]});
  const e=new SemanticExecution(c,[{marble:{id:'m'},component:'a'}]);
  assert.deepEqual(e.locateMarble('m').cell,[4,2,0]);
  e.step();
  assert.deepEqual(e.locateMarble('m',.249).cell,[4,2,0]);
  assert.deepEqual(e.locateMarble('m',.25).cell,[4,2,1]);
  assert.deepEqual(e.locateMarble('m',1).cell,[4,2,2]);
  assert.equal(e.locateMarble('m',1).component,'b');
  e.step();
  assert.equal(e.locateMarble('m').cell,null);
  assert.equal(e.locateMarble('m').component,null);
});

test('Serialized wait remains in the first declared cell; rotated placement is integer',()=>{
  const a=placeOnLattice(track({stateful:true}),'a',[0,0,0],1);
  const c=new Circuit([a],{cellSize:CELL_SIZE});
  const e=new SemanticExecution(c,['r','b'].map(id=>({marble:{id},component:'a'})));
  assert.deepEqual(c.cellPort('a','in'),{cell:[0,0,-1],face:'west'});
  e.step(); e.step();
  assert.deepEqual(e.locateMarble('b',1.9).cell,[0,0,-1]);
  assert.deepEqual(e.locateMarble('b',2.49).cell,[0,0,-1]);
  assert.deepEqual(e.locateMarble('b',2.5).cell,[1,0,-1]);
  assert.equal(e.componentState('a'),2);
});

test('Reject nonpositive stages and leave undeclared internal cells unknown',()=>{
  assert.throws(()=>track({invalid:true}),/timed cell stage/);
  const a=placeOnLattice(tGate(),'reader');
  const e=new SemanticExecution(new Circuit([a],{cellSize:CELL_SIZE}),[{marble:{id:'m'},component:'reader'}]);
  assert.deepEqual(e.locateMarble('m').cell,[1,1,0]);
  e.step();
  assert.equal(e.locateMarble('m',.5).cell,null);
  assert.equal(e.locateMarble('m',.5).component,'reader');
});
test('Recursive inspection names cell bounds, geometry, and the rocker subparts',()=>{
  const a=placeOnLattice(tGate(),'reader');
  const sub=Composition.fromInstances('switch',[a]);
  const c=new Circuit([a],{cellSize:CELL_SIZE,composition:new Composition('machine',[sub])});
  assert.throws(()=>c.describeAssembly({marbleDiameter:CELL_SIZE}),/exceed marble/);
  const tree=c.describeAssembly({marbleDiameter:.022}), leaf=tree.children[0].children[0];
  assert.equal(leaf.id,'reader');
  assert.deepEqual(leaf.cellBounds.max,[3,2,3]);
  assert.deepEqual(leaf.cellPorts.in,{cell:[1,1,0],face:'north'});
  assert.equal(leaf.geometry.bodies.find(x=>x.id==='reader/rocker').shape.children.length,2);
});


test('Cross can select different paths with the same entry and exit',()=>{
  const a=placeOnLattice(track({stateful:true,detour:true}),'a');
  const c=new Circuit([a],{cellSize:CELL_SIZE});
  const e=new SemanticExecution(c,['first','second'].map(id=>({marble:{id},component:'a'})));
  e.step(); e.step();
  assert.deepEqual(e.locateMarble('first',.5).cell,[0,0,1]);
  assert.deepEqual(e.locateMarble('second',2.5).cell,[1,0,0]);
  assert.equal(e.locateMarble('first',.5).routeId,'direct');
  assert.equal(e.locateMarble('second',2.5).routeId,'around');
  assert.equal(e.locateMarble('first',.5).output,'out');
  assert.equal(e.locateMarble('second',2.5).output,'out');
  assert.throws(()=>c.cellRoute('a','wrong','out','around'),/Invalid selected/);
});
