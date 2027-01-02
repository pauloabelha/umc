import {Component} from '../../../../src/component.js';
import {stateReader} from '../../../../src/transition-table.js';
import {rfBit, rfDecjz} from './library/rf-bit.mjs';
import {sharedFromRF} from './library/shared-from-rf.mjs';

const choices = ['00', '01', '10', '11'];
const cleared = ['00', '11'];
const lessons = [
  {
    poses: choices,
    make: s => rfBit(+s[0], +s[1]),
    orders: [['READ', 'FLIP', 'READ'], ['FLIP', 'READ', 'READ']],
    copy: [
      '07 · The Shared Bit and the RF-bit', 'RF-bit',
      'READ reports the stored digit without changing it. FLIP complements it. Two Shared Bits X and Y store the digit as the parity of their poses.',
      'Start at XY = 10. Read twice. Does the digit or the pair of poses change?',
      'A lone Shared Bit loses the answer when its pose is restored through Blind. The second Shared Bit preserves the logical digit through the return.'
    ],
  },
  {
    poses: choices.flatMap(b => choices.map(a => b + a)),
    make: rfDecjz,
    copy: [
      '08 · Decrement or jump if zero', 'DECJZ with two RF-bits',
      'Read A, the low digit. If A is zero, read B. Two zeros take the Zero outlet; otherwise flip the first one and every lower digit.',
      'Start at BA = 10. Which track makes the marble continue after the intermediate 00?',
      'A.R1 and B.Done can merge because both require A.FLIP as the same continuation.'
    ],
  },
  {
    poses: choices.flatMap(t => cleared.flatMap(p => cleared.map(q => t + p + q))),
    make: s => sharedFromRF(s.slice(0, 2), s.slice(2, 4), s.slice(4)),
    copy: [
      '11 · Universality', 'Shared Bit made from RF-bits',
      'Three RF-bits T, P and Q and two Merges implement the Shared Bit. T stores the digit. P and Q distinguish the two continuations and both clear at readiness.',
      'Try S (Branch) and L (Blind) without resetting. Do P and Q return to zero?',
      'P alone cannot distinguish the two destinations of its Done outlet. Q supplies the second return path.'
    ],
  },
];
export const rfLessons = lessons.map(spec => {
  const {lessonId, kind, presentation, probe} = Component.describe(spec.make(spec.poses[0]));
  // The table depends on the factory and the complete pose domain, never on the live session.
  let rows;
  return Object.freeze({
    ...spec,
    id: lessonId,
    name: kind,
    poses: Object.freeze(spec.poses),
    poseLabel: presentation.poseLabel,
    request: probe.request,
    get rows() { return rows ??= Object.freeze(rfRows(spec).map(Object.freeze)); },
  });
});
export const rfById = new Map(rfLessons.map(s => [s.id, s]));

// A Shared Bit exposes its data lever. Composite probes order child readouts
// and may project a pair of poses onto their parity. Names come from the board.
const readers=new WeakMap();
function read(component,state){
  if(!readers.has(component))readers.set(component,stateReader(component));
  return readers.get(component)(state);
}
export function rfState(component, state) {
  const {probe, children} = Component.describe(component);
  if (!probe.readout) {
    const value = read(component,state);
    return {poses: value, value, children: Object.fromEntries(children.map(child => [child.id,read(child,state.children[child.id])]))};
  }
  const {parts, parity} = probe.readout;
  const readings = parts.map(id => rfState(children.find(c => c.id === id), state.children[id]));
  const values = readings.map(r => r.value);
  return {
    poses: readings.map(r => r.poses).join(''),
    value: parity ? String(Number(values[0] !== values[1])) : values.join(''),
    children: Object.fromEntries(parts.map((id, i) => [id, values[i]])),
  };
}

export function emissions(outputs) {
  return Object.entries(outputs).flatMap(([port, tokens]) => tokens.map(t => port + ': ' + t.material));
}

function call(session, inlet, material) {
  const result = session.run({[inlet]: [{id: 'caller', material}]}, {limit: 2048});
  if (!result.ready) throw Error('Incomplete RF transition');
  return result.outputs;
}

// Check every representative before merging equal logical transitions.
// Independent sessions keep the lesson's live state untouched.
export function rfRows(spec) {
  const rows = new Map();
  for (const poses of spec.poses) {
    const node = spec.make(poses);
    const {inputs, probe} = Component.describe(node);
    for (const inlet of inputs) {
      if(!probe.request&&!probe.materialIndependent)throw Error('Declare request or material independence for compact table');
      const types=probe.request?[probe.request]:node.inputTypes[inlet];
      for(const material of types){
        const session=node.semantic(), before=rfState(node,session.state).value;
        const outputs=call(session,inlet,material),after=rfState(node,session.state).value;
        const independent=!probe.request&&probe.materialIndependent;
        if(independent&&Object.values(outputs).flat().some(t=>t.material!==material))
          throw Error('Material-independent projection changes a marble type');
        const exits=independent?Object.entries(outputs).flatMap(([port,ts])=>ts.map(()=>port+': M')):emissions(outputs);
        const key=inlet+'|'+before+((independent||probe.request)?'':'|'+material);
        const row=[inlet,before,after,exits.join(', ')];
        if(rows.has(key)&&rows.get(key).some((v,i)=>v!==row[i]))
          throw Error('Representation changes contract');
        rows.set(key,row);
      }
    }
  }
  return [...rows.values()];
}

export function rfExchange(spec) {
  const node = spec.make(spec.poses[0]);
  return spec.orders.map(orders => {
    const session = node.semantic();
    const exits = orders.flatMap(inlet =>
      Object.entries(call(session, inlet, spec.request)).flatMap(([port, ts]) => ts.map(() => port)),
    );
    return {orders, exits, poses: rfState(node, session.state).poses};
  });
}


// A separate diagnostic, not an admissible public request. Never bypass the
// interpreter's scheduling check or mutate the live session to compare orders.
export function overlapWitness(component, entries) {
  if(entries.length!==2||entries[0][0]===entries[1][0])throw Error('Expected distinct inlet arrivals');
  const visitors=entries.map(([port,material],i)=>({port,token:{id:'overlap-'+i,material}}));
  const arrivals=Object.fromEntries(visitors.map(({port,token})=>[port,[token]]));
  let rejection;
  try{component.semantic().run(arrivals);}catch(e){rejection=e.message;}
  if(!rejection?.includes('Explicit arrival schedule required'))throw Error('Unordered overlap not rejected');
  const orders=[visitors,[...visitors].reverse()].map(order=>{
    const r=component.semantic().run(arrivals,{schedule:order.map(v=>v.token.id)});
    if(!r.ready)throw Error('Incomplete overlap diagnostic');
    return {order:order.map(v=>v.port+': '+v.token.material),exits:emissions(r.outputs),value:rfState(component,r.state).value};
  });
  return {rejection,orders};
}
