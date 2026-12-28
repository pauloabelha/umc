// A direct link can supersede the default bit before the first WASM
// initialization completes. Starting two copies invalidated live Rust handles.
import assert from 'node:assert/strict';
import {m08Dynamics} from '../m08/dynamics.mjs';
import {rippleDynamics} from '../m08/ripple.mjs';
import {createPhysical} from './physical.mjs';
import {initRapier} from './rapier.mjs';

const bit=m08Dynamics(0);
const loading=initRapier();
assert.equal(initRapier(),loading);
const [discarded,ripple,merge,tray,sorter]=await Promise.all([
  bit, rippleDynamics(1), ...['merge','barrel','magnetic'].map(k=>createPhysical(k))
]);
discarded.dispose();
for (const [rig,material,inlet,expected] of [
  [merge,'B','left','pass'], [tray,'C','in','waiting'], [sorter,'C','in','pass']
]) {
  rig.drop(material,inlet);
  while(rig.status==='running') rig.step();
  assert.equal(rig.status,expected);
  rig.dispose();
}
ripple.drop();
for(let i=0;i<5000 && !ripple.ready;i++) ripple.step();
assert.equal(ripple.events.at(-1)?.word,2);
ripple.dispose();
console.log('PASS · overlapping setup, disposal and independent retained worlds');
