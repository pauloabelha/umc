import {typeLabels} from './materials.mjs';
import {Component} from '../../../../../src/component.js';
import {instance} from '../mechanisms/assembly.mjs';
import {deviceContact} from '../mechanisms/contracts.mjs';
import {notes} from '../mechanisms/observations.mjs';

const source = 'research/vtech/lab/booklet/mechanisms/assembly.mjs';
const parts = {
  'M-18': {
    gravity: 'fall', stores: true,
    label: 'Tipping tray',
    transition: 'Retain the first marble. A second of the other material discharges both.',
    geometry: 'M-18 scoop and pivot from the 5194 inventory.',
    limits: 'The equal-material case has no qualified rule. Mass balance, drag and rearming need measurements.',
  },
  'M-03': {
    gravity: 'fall', transparent: true,
    label: 'Bowl',
    transition: 'Both approaches descend through one aperture. The material is unchanged.',
    geometry: 'Octagonal M-03 collector from the 5036 guide.',
    limits: 'Opposing entries and downstream capture are unmeasured.',
  },
  'M-56': {
    stockAliases: Object.freeze({out: 'control', drop: 'helper'}),
    gravity: 'open',
    label: 'Magnetic strip',
    transition: 'B drops to helper. C crosses to control.',
    geometry: 'M-56 strip and end clips from the magnetic set.',
    limits: 'The magnetic field, release angle and spacing need calibration.',
  },
  'T-08': {
    gravity: 'fall', transparent: true,
    label: 'Ramp',
    transition: 'Pass each marble downhill.',
    geometry: 'T-08 open channel from the 5036 and 5194 inventories.',
    limits: 'Incoming speed and contact friction affect capture.',
  },
  'T-17': {
    gravity: 'open', transparent: true,
    label: 'Lower catch',
    transition: 'Carry an arriving marble along the lower channel.',
    geometry: 'T-17 receiver in the separator fixture.',
    limits: 'The falling marble must clear the lip.',
  },
  'B-01': {
    gravity: 'open', transparent: true,
    label: 'Far receiver',
    transition: 'Carry an arriving marble along the far channel.',
    geometry: 'B-01 straight in the separator fixture.',
    limits: 'The magnetic crossing must reach its inlet.',
  },
};
const modules = {
  merge: {
    presentation: {
      notes: notes({
        scope:
          'Two proposed T-08 approaches feed the M-03 bowl. A downward crossing ends this test. The downstream T-10 spiral still jams in broader tests.',
        proof: 'The room model treats a merge as a wire joining a common destination.',
      }),
      direction: [3, 13, 7],
      flat: [0, 1, .0001],
    },
    probe: () => ({materialIndependent: true}),
    open: models => models.makeMerge,
    kind: 'Merge',
    state: 'Nothing is retained.',
    transition: 'Feed either ramp. The common outlet preserves the marble but loses the inlet identity.',
    geometry: 'Two T-08 ramps feed one M-03 bowl.',
    limits: 'The receiving spiral is outside this assembly.',
  },
  barrel: {
    presentation: {
      notes: notes({
        scope:
          'A hinged M-18 tray releases the marbles onto a candidate T-08 receiver. First retention is checked at 1.5 s and rearm 3 s after the second drop. Wider tests found escapes and failed releases.',
        proof:
          'The room model releases two different marbles together. The tray may discharge them at different times.',
      }),
      direction: [4.5, 6, 13],
    },
    probe: board => ({store: board.children.find(c => parts[c.kind].stores).id}),
    optimization: {protected: 'The tray releases a pair together. Its receiver must carry both marbles.'},
    open: models => models.makeBarrel,
    kind: 'Barrel',
    state: 'Empty, holding B, or holding C.',
    transition: 'The first arrival waits. A mixed pair tips the tray and both marbles reach the receiver.',
    geometry: 'M-18 tray and T-08 receiver.',
    limits: 'Wait for both exits and rearm. Same-material pairs lie outside the tested contract.',
  },
  magnetic: {
    presentation: {
      notes: notes({
        limits: 'barrel-sorter-lateral-envelope.md',
        semantic: 'The M-56 is the magnetic rail. B drops into the T-17 bend. C reaches the blue receiver.',
        physical:
          'Paths show the last measured flight of each marble. B is cyan, C is orange. Mounts are unmeasured.',
        scope:
          'The amber rail follows the VTech illustrations. The T-17 bend and extended blue receiver are estimates. The isolated test starts the ball just beneath the rail. Shared bit tests the approach from the barrel.',
        proof: 'The room model assumes separation by material. It does not establish magnetic capture.',
      }),
      direction: [6, 7, 11],
      paths: true,
    },
    open: models => models.makeSorter,
    kind: 'Magnetic separator',
    state: 'No logical memory.',
    transition: 'Follow B to the near catch, C to the far receiver.',
    geometry: 'M-56 strip, T-17 lower catch and B-01 straight.',
    limits: 'Speed, approach angle and the gap between arrivals affect separation.',
  },
};

export const deviceNames = Object.freeze(Object.keys(modules));

// A catalog entry owns its installation and camera. Inspection and semantic
// runs need neither a physics world nor a browser.
export function device(name, id, held = [], resident = false) {
  if (!Object.hasOwn(modules, name)) throw Error('Unknown device ' + name);
  const {kind, state, transition, geometry, limits, probe, presentation, optimization, open} = modules[name];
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
    probe: probe?.(board),
    optimization,
    presentation,
    async install(component, options) {
      const models = await import('../mechanisms/physical.mjs');
      return models.installDevice(component, open(models), options);
    },
    async display(component, host, {view, semantic = false}) {
      if (view !== 'installation') throw Error('Unsupported component view: ' + view);
      const {createMechanismView} = await import('../mechanisms/view.mjs');
      const session = createMechanismView(component, host);
      session.show(!semantic);
      return session;
    },
    build() {
      const wires = [
        ...inputs.map((k) => ({from: board.id + '.' + k, to: entries[k]})),
        ...edges,
        ...Object.entries(exits).map(([from, k]) => ({from, to: board.id + '.' + k})),
      ];
      const children = board.children.map(({id, kind}) => {
        const {label, transition, geometry, limits, gravity, stores, transparent} = parts[kind];
        const contact = deviceContact(kind);
        const pins = (key) =>
          wires.filter((w) => w[key].startsWith(id + '.')).map((w) => w[key].split('.')[1]);
        return Component.leaf({
          id,
          kind,
          stockProfile: kind,
          stockAliases: parts[kind].stockAliases,
          label,
          inputs: pins('to'),
          outputs: pins('from'),
          transition,
          geometry,
          limits,
          source,
          gravity,
          optimization: transparent ? {transparent: true} : undefined,
          state: stores ? state : 'None',
          held: stores ? held : [],
          probe: stores ? {store: id} : undefined,
          resident: stores && resident,
          // The mixed pair is symmetric. Three simultaneous arrivals
          // require an explicit order to establish who stays behind.
          commutes: stores ? (visitors, s) => !s.held.length && visitors.length === 2 : true,
          receive({input, token, held}) {
            const arrivals = [...held, token];
            const output = contact(input, arrivals[0].material, arrivals[1]?.material);
            return {value: null, output, emitted: output ? arrivals : [], held: output ? [] : arrivals};
          },
        });
      });
      return {children, wires};
    },
  });
}
