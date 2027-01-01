import {typeLabels} from './materials.mjs';
import {Component} from '../../../../../src/component.js';
import {instance} from '../mechanisms/assembly.mjs';
import {deviceOutlet} from '../mechanisms/contracts.mjs';

const source = 'research/vtech/lab/booklet/mechanisms/assembly.mjs';
const parts = {
  'M-18': [
    'Tipping tray',
    'Retain the first marble. A second of the other material discharges both.',
    'M-18 scoop and pivot from the 5194 inventory.',
    'The equal-material case has no qualified rule. Mass balance, drag and rearming need measurements.',
  ],
  'M-03': [
    'Bowl',
    'Both approaches descend through one aperture. The material is unchanged.',
    'Octagonal M-03 collector from the 5036 guide.',
    'Opposing entries and downstream capture are unmeasured.',
  ],
  'M-56': [
    'Magnetic strip',
    'B drops to helper. C crosses to control.',
    'M-56 strip and end clips from the magnetic set.',
    'The magnetic field, release angle and spacing need calibration.',
  ],
  'T-08': [
    'Ramp',
    'Pass each marble downhill.',
    'T-08 open channel from the 5036 and 5194 inventories.',
    'Incoming speed and contact friction affect capture.',
  ],
  'T-17': [
    'Lower catch',
    'Carry an arriving marble along the lower channel.',
    'T-17 receiver in the separator fixture.',
    'The falling marble must clear the lip.',
  ],
  'B-01': [
    'Far receiver',
    'Carry an arriving marble along the far channel.',
    'B-01 straight in the separator fixture.',
    'The magnetic crossing must reach its inlet.',
  ],
};
const modules = {
  merge: [
    'Merge',
    'Nothing is retained.',
    'Feed either ramp. The common outlet preserves the marble but loses the inlet identity.',
    'Two T-08 ramps feed one M-03 bowl.',
    'The receiving spiral is outside this assembly.',
  ],
  barrel: [
    'Barrel',
    'Empty, holding B, or holding C.',
    'The first arrival waits. A mixed pair tips the tray and both marbles reach the receiver.',
    'M-18 tray and T-08 receiver.',
    'Wait for both exits and rearm. Same-material pairs lie outside the tested contract.',
  ],
  magnetic: [
    'Magnetic separator',
    'No logical memory.',
    'Follow B to the near catch, C to the far receiver.',
    'M-56 strip, T-17 lower catch and B-01 straight.',
    'Speed, approach angle and the gap between arrivals affect separation.',
  ],
};

export function device(name, id, held = [], resident = false) {
  const [kind, state, transition, geometry, limits] = modules[name];
  const board = instance(name, id);
  const {entries, edges, exits} = board;
  const inputs = Object.keys(entries),
    outputs = Object.values(exits);
  return Component.compose({
    id: board.id,
    typeLabels,
    kind,
    inputs,
    outputs,
    state,
    transition,
    geometry,
    limits,
    source,
    lessonId: name,
    probe: name === 'barrel'
      ? {store: board.children.find((c) => c.kind === 'M-18').id}
      : name === 'merge' ? {materialIndependent: true} : undefined,
    build() {
      const wires = [
        ...inputs.map((k) => ({from: board.id + '.' + k, to: entries[k]})),
        ...edges,
        ...Object.entries(exits).map(([from, k]) => ({from, to: board.id + '.' + k})),
      ];
      const children = board.children.map(({id, kind}) => {
        const [label, transition, geometry, limits] = parts[kind];
        const pins = (key) =>
          wires.filter((w) => w[key].startsWith(id + '.')).map((w) => w[key].split('.')[1]);
        const tray = kind === 'M-18';
        return Component.leaf({
          id,
          kind,
          label,
          inputs: pins('to'),
          outputs: pins('from'),
          transition,
          geometry,
          limits,
          source,
          gravity: ['M-18', 'T-08', 'M-03'].includes(kind) ? 'fall' : 'open',
          state: tray ? state : 'None',
          held: tray ? held : [],
          probe: tray ? {store: id} : undefined,
          resident: tray && resident,
          // The mixed pair is symmetric. Three simultaneous arrivals
          // require an explicit order to establish who stays behind.
          commutes: tray ? (visitors, s) => !s.held.length && visitors.length === 2 : true,
          receive({input, token, held}) {
            const arrivals = [...held, token];
            const output = deviceOutlet(kind, input, ...arrivals.map((t) => t.material));
            return {value: null, output, emitted: output ? arrivals : [], held: output ? [] : arrivals};
          },
        });
      });
      return {children, wires};
    },
  });
}
