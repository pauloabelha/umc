import test from 'node:test';
import assert from 'node:assert/strict';
import {Circuit} from '../src/circuit.js';
import {Composition} from '../src/composition.js';
import {straightTrack} from '../src/components/straight-track.js';
import {ferry} from '../src/components/ferry.js';
import {tGate} from '../src/components/t-gate.js';
import {scopePlacement} from '../research/vtech/lab/booklet/connected/contract.mjs';
import {describeParts} from '../research/vtech/lab/booklet/m08/assembly.mjs';
import {hingeObserver} from '../src/simulator/physical-observer.js';
import {experimentScene} from '../src/simulator/catalog.js';

test('Ownership is an explicit occurrence, not a string-prefix convention',()=>{
  const a=scopePlacement(ferry().instantiate('local'),'A/Wheel');
  const b=scopePlacement(ferry().instantiate('local',{position:[.5,0,0]}),'B/Wheel');
  const c=scopePlacement(ferry().instantiate('local',{position:[1,0,0]}),'A');
  const circuit=new Circuit([a,b,c]);
  const scene=describeParts(circuit);
  const ids=new Set(scene.parts.map(p=>p.id));
  assert.deepEqual(ids,new Set(['A/Wheel','B/Wheel','A']));
  assert(scene.bodies.every(body=>ids.has(body.owner)));
  for(const part of circuit.instances){
    const own=scene.bodies.filter(b=>b.owner===part.id);
    assert(own.length>0);
    assert.deepEqual(own.map(b=>b.id),part.component.physical(part.id).bodies.map(b=>b.id));
  }
  const generic=experimentScene({circuit,marble:{id:'M',radius:.011,mass:.005,position:[0,.5,0]}});
  assert(generic.bodies.filter(b=>b.shape.kind!=='sphere').every(b=>ids.has(b.owner)));
});
test('Nested hinge observers conserve exact names including slashes',()=>{
  const a=scopePlacement(tGate().instantiate('local'),'A/D');
  const b=scopePlacement(tGate().instantiate('local',{position:[.5,0,0]}),'B/D');
  const circuit=new Circuit([a,b]);
  const observe=hingeObserver(circuit);
  const sample=circuit.bodies().filter(b=>b.hinge).map(({id,rotation})=>({id,rotation}));
  assert(sample.length>0);
  assert.deepEqual(Object.keys(observe(sample)).sort(),['A/D','B/D']);
});

test('Placement remap preserves nested composition and revalidates exact mating',()=>{
  const rail=straightTrack({length:.30});
  const a=rail.instantiate('one'), b=rail.instantiate('two',{position:[.30,0,0]});
  const original=new Circuit([a,b],{
    scale:2,speed:3,
    connections:[{from:{component:'one',port:'out'},to:{component:'two',port:'in'}}],
    composition:new Composition('path',[Composition.fromInstances('left',[a]),Composition.fromInstances('right',[b])]),
  });
  let called=0;
  const next=original.remapPlacements(p=>{called++;return scopePlacement(p,'parent/'+p.id,[.1,.2,.3])});
  assert.equal(called,2);
  assert.equal(next.level,original.level);
  assert.deepEqual(next.composition.children.map(x=>x.name),['left','right']);
  assert.equal(next.scale,2);assert.equal(next.speed,3);
  const node=next.contract({entries:{feed:'parent/one.in'},exits:{take:'parent/two.out'}});
  const frames=node.portFrames();
  assert.deepEqual(frames.feed.position,next.port('parent/one','in').position);
  assert.deepEqual(frames.take.position,next.port('parent/two','out').position);
  assert.deepEqual(next.connections,[{from:{component:'parent/one',port:'out'},to:{component:'parent/two',port:'in'}}]);
  assert.throws(()=>original.remapPlacements(p=>p.id==='two'?scopePlacement(p,p.id,[.1,0,0]):p),/frames must meet/);
  assert.throws(()=>original.remapPlacements(p=>straightTrack().instantiate(p.id)),/preserve the Component definition/);
});
