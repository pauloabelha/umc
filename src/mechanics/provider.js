import {describe} from '../reflection.js';
import {assertMaterial, materials} from '../ports.js';

const vector = v => Array.isArray(v) && v.length === 3 && Number.isFinite(v[0]) && Number.isFinite(v[1]) && Number.isFinite(v[2]);
export function marble(m) {
  if (!m || !materials.includes(m.material) || !vector(m.position) || !vector(m.velocity) || !vector(m.spin))
    throw Error('Expected material and full position/velocity/spin');
  return m;
}

// A finite relation over one ready leaf. Providers must be pure, including
// their retained state and the marble payloads shared by alternative outcomes.
export function mechanicalComponent({definition, id=definition?.id ?? definition?.name, transition}) {
  if (!definition || !id || typeof transition !== 'function') throw Error('Invalid component');
  const {inputs:inlets, outputs:outlets, inputTypes, outputTypes} = describe(definition);
  function step(state, event) {
    if (!inlets.includes(event.port) || !Number.isFinite(event.time)) throw Error('Invalid arrival');
    assertMaterial(inputTypes, event.port, marble(event.marble).material);
    const outcomes = transition(state, event);
    if (!Array.isArray(outcomes)) throw Error('Expected explicit finite outcome relation');
    for (const o of outcomes) {
      if (o.status === 'failed') {
        if (typeof o.reason !== 'string' || !o.reason) throw Error('Missing failure reason');
        continue;
      }
      if (o.status !== undefined && o.status !== 'ready') throw Error('Invalid outcome status');
      if (!Object.hasOwn(o,'state') || !Number.isFinite(o.readyAt) ||
          o.readyAt < event.time || !Array.isArray(o.outputs))
        throw Error('Invalid retained-state/ready contract');
      for (const e of o.outputs) {
        if (!outlets.includes(e.port) || !Number.isFinite(e.time) || e.time < event.time || e.time > o.readyAt)
          throw Error('Invalid emission boundary');
        assertMaterial(outputTypes, e.port, marble(e.marble).material);
      }
    }
    return outcomes;
  }
  return Object.freeze({definition, id, inlets, outlets, step});
}
