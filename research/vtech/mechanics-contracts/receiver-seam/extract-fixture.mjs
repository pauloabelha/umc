import {makeExperiment} from './src/simulator/catalog.js';
import {straightTrack} from './src/components/straight-track.js';
import {Circuit} from './src/circuit.js';
const e=makeExperiment({component:'t-gate',scale:1,initialState:'left'});
const sides=['left','right'];
const tracks=sides.map(side=>straightTrack().instantiate('receiver-'+side,{position:e.circuit.port('gate',side).position,yaw:side==='left'?Math.PI:0}));
const connections=sides.map(side=>({from:{component:'gate',port:side},to:{component:'receiver-'+side,port:'in'}}));
const c=new Circuit([e.instance,...tracks],{connections});
console.log(JSON.stringify({marble:e.marble,bodies:c.bodies(),connections,
  ports:sides.flatMap(side=>[{gate:side,port:c.port('gate',side)},{receiver:side,entry:c.port('receiver-'+side,'in')},{receiver:side,exit:c.port('receiver-'+side,'out')}])},null,2));
