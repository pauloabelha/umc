// Source-level geometry only: no physics stepping, no state changes.
// Copy to the root of the pinned rocker-readiness source tree and run.
import {makeExperiment} from './src/simulator/catalog.js';
const e = makeExperiment({component:'t-gate',scale:1});
console.log(JSON.stringify({
  marble:e.marble,
  bodies:[...e.circuit.bodies()],
  ports:['left','right'].map(p=>e.circuit.port('gate',p))
},null,2));
