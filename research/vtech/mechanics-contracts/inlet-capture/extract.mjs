// Run from the archived source root (or copy this script into it).
import {makeExperiment} from './src/simulator/catalog.js';
let e=makeExperiment({component:'t-gate',scale:1,initialState:'left'});
console.log(JSON.stringify({marble:e.marble,port:e.circuit.port('gate','in'),bodies:e.circuit.bodies()},null,2));
