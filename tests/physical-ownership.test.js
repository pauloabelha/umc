import test from 'node:test';
import assert from 'node:assert/strict';
import {Circuit} from '../src/circuit.js';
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
