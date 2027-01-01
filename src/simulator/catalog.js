import {MARBLE_FRICTION} from '../materials.js';
import {Composition} from '../composition.js';
import {makeLatticeMachineExperiment} from '../machine/lattice-machine.js';
import {makeSharedRegisterExperiment} from '../machine/shared-register.js';
import {makeIncrementExperiment} from '../machine/increment-register.js';
import {makeJumpExperiment} from './jump-experiment.js';
import {makeCounterExperiment} from './counter-experiment.js';
import {makeLatticeExperiment} from './lattice-experiment.js';
import {makeFerrisGateLoop} from './ferris-gate-loop.js';
import {straightTrack} from '../components/straight-track.js';
import {curveTrack} from '../components/curve-track.js';
import {ramp} from '../components/ramp.js';
import {ferry} from '../components/ferry.js';
import {makePathExperiment} from './path-experiment.js';
import {add,yawVector} from '../geometry/transforms.js';

// UI metadata stays serializable. Each lesson declares its own constructor.
const lessons = [
  {build: (e, o, {bits}) => makeLatticeMachineExperiment(e, {...o, bits}), tour: 3,
    entry: {id:'seven-instruction-lattice',label:'Seven-instruction machine',kind:'Assembly',count:113,description:'Shared INC registers, explicit JUMP tracks, Ferris wheels and T-gates. Finite registers stop on overflow.'}},
  {build: makeSharedRegisterExperiment,
    entry: {id:'shared-register',label:'INC · collector and return',kind:'Instruction assembly',count:15,modes:['semantic'],description:'All successful carry paths collect into one return T-gate. Proposed lattice routing for shared register a.'}},
  {build: (e, o) => makeIncrementExperiment(e, {...o, bits:2, value:1n}), bench: true,
    entry: {id:'two-bit-carry',label:'Two-Bit Carry',kind:'Assembly',count:3,step:3,description:'Watch 01 → 10. The same marble flips the low bit, carries into the high bit, and exits. No return.'}},
  {build: makeIncrementExperiment,
    entry: {id:'inc-register',label:'INC · four-bit register',kind:'Instruction assembly',count:7,description:'Four physical seesaws with level carry curves. Watch 7 become 8; the final right exit reports overflow.'}},
  {build: makeJumpExperiment,
    entry: {id:'jump-machine',label:'Five-address routing demo',kind:'Archived concept',count:5,closed:true,modes:['semantic'],description:'Routing addresses, not INC/JUMP instructions. Uses an abstract lift; not VTech-buildable.'}},
  {build: makeCounterExperiment, bench: true,
    entry: {id:'two-bit-counter',label:'Two-bit counter',kind:'Abstract wiring',count:9,closed:true,modes:['semantic'],description:'Count 00 → 01 → 10 → 11 → 00. Uses an abstract return lift; not a physical VTech assembly.'}},
  {build: (e, o, {initialState}) => makeLatticeExperiment(e, {...o, initialState}), bench: true,
    entry: {id:'t-gate',label:'T-gate · two-level seesaw',kind:'Component',count:1,description:'A passive seesaw and divider alternate the lower exits. Occupies two levels; descends one level.'}},
  {build: (e, o, {initialState}) => makeFerrisGateLoop(e, {...o, initialState}), bench: true, tour: 2,
    entry: {id:'toggle-loop',label:'One-Bit Loop',kind:'Assembly',count:16,step:2,closed:true,description:'A single marble returns and flips the same bit on each lap.'}},
  {build: part(straightTrack), bench: true,
    entry: {id:'straight-track',label:'Straight track',kind:'Component',count:1,description:'Level track; requires incoming momentum.'}},
  {build: part(curveTrack), bench: true,
    entry: {id:'curve-track',label:'90° curve',kind:'Component',count:1,description:'A level quarter turn; requires incoming momentum.'}},
  {build: part(ferry, 5), bench: true,
    entry: {id:'ferry',label:'Ferris elevator',kind:'Prototype',count:1,description:'A continuously rotating eight-pocket wheel lifts and releases marbles.'}},
  {build: part(ramp), bench: true,
    entry: {id:'ramp',label:'Ramp',kind:'Component',count:1,description:'A descending channel with smooth entry and exit.'}},
  {build: twoTracks, bench: true,
    entry: {id:'two-tracks',label:'Two connected tracks',kind:'Assembly',count:2,description:'Two instances joined at their ports. One continuous path.'}},
  {build: simpleLoop, bench: true, tour: 1,
    entry: {id:'closed-loop',label:'Simple Loop',kind:'Assembly',count:9,step:1,closed:true,description:'An elevator, four bends, three tracks, and a ramp return the marble to the start.'}},
];
const byId = new Map(lessons.map(lesson => [lesson.entry.id, lesson]));
const entries = list => Object.freeze(list.map(({entry}) => Object.freeze(entry)));
export const componentCatalog = entries(lessons);
export const physicalCatalog = entries(lessons.filter(({entry}) => !entry.modes));
export const benchCatalog = entries(lessons.filter(lesson => lesson.bench));
export const catalog = entries(lessons.filter(lesson => lesson.tour).sort((a,b) => a.tour - b.tour));

export function makeExperiment({
  component = 'straight-track', scale = 1, speed = 1, expectedDuration = 1,
  initialState = 'left', bits = 4,
} = {}) {
  const lesson = byId.get(component);
  if (!lesson) throw new Error('Unknown component');
  return lesson.build(lesson.entry, {scale, speed, expectedDuration}, {initialState, bits});
}

function part(factory, duration = 1) {
  return (entry, options) => {
    const definition = factory({expectedDuration: duration * options.expectedDuration});
    return makePathExperiment(entry, [definition.instantiate('component')], options);
  };
}

function twoTracks(entry, options) {
  const track = straightTrack({expectedDuration: options.expectedDuration});
  return makePathExperiment(entry, [
    track.instantiate('track-1'),
    track.instantiate('track-2', {position: track.ports.out.position}),
  ], options);
}

function simpleLoop(entry, options) {
  const {expectedDuration} = options;
  const instances = [];
  const elevator=ferry({expectedDuration:expectedDuration*5});
  const lift=elevator.ports.out.position[1],reach=elevator.ports.out.position[0];
  const definitions=[
    ['elevator',elevator,0],
    ['top-track',straightTrack({length:.06,smoothEnds:true,expectedDuration}),0],
    ['bend-1',curveTrack({radius:.06,expectedDuration}),0],
    ['ramp',ramp({length:.18,drop:lift,expectedDuration}),-Math.PI/2],
    ['bend-2',curveTrack({radius:.06,expectedDuration}),-Math.PI/2],
    ['back-track',straightTrack({length:.06+reach,smoothEnds:true,expectedDuration}),-Math.PI],
    ['bend-3',curveTrack({radius:.06,expectedDuration}),-Math.PI],
    ['return-track',straightTrack({length:.18,smoothEnds:true,expectedDuration}),-3*Math.PI/2],
    ['bend-4',curveTrack({radius:.06,expectedDuration}),-3*Math.PI/2],
  ];
  let end=[0,0,0];
  for(const [id,definition,yaw] of definitions) {
    const position=add(end,yawVector(definition.ports.in.position,yaw).map(v=>-v));
    instances.push(definition.instantiate(id,{position,yaw}));
    end=add(position,yawVector(definition.ports.out.position,yaw));
  }
  const composition = new Composition(entry.label, [
    Composition.leaf(instances[0]),
    Composition.fromInstances('Ramp and return tracks', instances.slice(1)),
  ]);
  return makePathExperiment(entry, instances, {...options, composition});
}

export function experimentScene({circuit,marble},timestep=1/240) {
  const {scale}=circuit;
  return {format:'umc-scene',version:1,scale,timestep,physicalSupported:circuit.physicalSupported,lattice:circuit.lattice,visuals:circuit.visuals(),gravity:[0,-9.81,0],bodies:[...circuit.bodies(),
    {id:marble.id,motion:'dynamic',shape:{kind:'sphere',radius:marble.radius*scale},position:marble.position.map(v=>v*scale),
      rotation:[0,0,0,1],mass:marble.mass*scale**3,velocity:(marble.velocity??[0,0,0]).map(v=>v*Math.sqrt(scale)),friction:MARBLE_FRICTION,restitution:0}]};
}
