import {makeRelay} from '../relay/model.mjs';
import {mountRoom} from '../relay/view.mjs';
import {boardCore} from '../connected/contract.mjs';
import {jointCore, swappedTopology} from '../joint-room/contract.mjs';
import {typeLabels} from './materials.mjs';
// The book chooses examples and supplies backends. It never edits a component's wiring.
import {content, mechanismText} from '../reader-content.mjs';
import {simpleExperiment} from '../loop/simple.mjs';
import {boardRun} from '../board-run.mjs';
import {bench} from '../bench.mjs';
import {createMechanismView} from '../mechanisms/view.mjs';
import {roomBench} from '../room-bench.mjs';
import {mountRF} from '../rf-reader.mjs';
import {rfLessons} from '../rf-model.mjs';

const layout = {
  id: 'room-layout',
  query: 'returns',
  label: 'Shared bit design. Changing resets the simulation',
  start: {relay: 'umc'},
  prompt: {
    compact: 'Which requests bring the same helper back to the barrel?',
    shared: 'Which two returns can use the same wheels at different times?',
  },
  options: [
    ['shared', '8 · shared'],
    ['relay', '2 barrels'],
    ['compact', '19 · prototype'],
    ['reference', '58 · reference'],
  ],
};
const load = {
  id: 'load-material',
  label: 'Type',
  options: Object.entries(typeLabels),
};
// The chapter order is editorial. Factories declare how to construct a
// lesson. Every adapter below consumes the selected component contract.
function chapter(id, name, fields = {}) {
  return {id, name, query: 'lesson', copy: content[id], group: 'Components · UMC and VTech', ...fields};
}

function mechanism(id, name) {
  return chapter(id, name, {
    copy: mechanismText[id], query: 'mechanism', standalone: true, adapter: device,
  });
}

function projected(spec) {
  const {id, name, poses, poseLabel: label} = spec;
  return chapter(id, name, {
    copy: spec.copy, standalone: true, component: spec.make,
    option: {id: id + '-poses', query: 'poses', label, options: poses.map(p => [p, p])},
    adapter(context) {
      const {component} = context;
      const mount = mode => host => component.render(host, {
        renderer: (node, target) => mountRF(target, node, spec, mode),
      });
      const wiring = {
        umc: {host: 'inside-window', mount: mount('umc'), badge: 'Component wiring',
          note: 'Follow the named component ports.'},
        native: {host: 'transport', mount: mount('native'),
          note: 'Follow the actual leaf contacts. Both semantic views use the same connected interpreter.'},
      };
      if (!component.installation) return wiring;
      const {physics, resolve, report} = roomSessions(context, component.installation);
      return {...wiring, physics, resolve, report};
    },
  });
}

// Adapters supply sessions, never chapter markup. The same projection can
// have its own solver or share a camera across independent executions.
function session(mount, physical = false) {
  return {
    host: physical ? 'physics-note' : 'transport',
    mount: (host) => mount(physical ? host.querySelector('#physical-scope') : host),
  };
}

function device({component}) {
  const surface = {
    host: 'mechanism',
    key: 'device',
    mount: (host) => component.render(host, {view: 'installation', renderer: createMechanismView}),
  };
  return {
    native: {
      ...surface,
      activate: (view) => view.show(false),
      note: 'A step executes a local component transition.',
    },
    physics: {...surface, activate: (view) => view.show(true)},
  };
}

function placed({component, input, assembly, graph}) {
  const start = (host, mode) => component.render(host, {
    renderer: (node, target) => bench(target, boardRun(node, input, mode, {assembly})),
  });
  return {
    native: component.outputs.length
      ? graph
      : {
          ...session((host) => start(host, 'semantic')),
          note: 'One marble circulates. Each step marks the next contact along the return.',
        },
    physics: session((host) => start(host, 'physics'), true),
  };
}

function connected(context) {
  return roomSessions(context, {
    ...context.component.installation,
    inventory: () => boardCore(context.input),
  });
}

function roomMap(component, mode) {
  return {
    host: mode === 'kit' ? 'transport' : 'inside-window',
    key: 'map-' + mode,
    mount: (host, back) => component.render(host, {
      renderer: (node, target) => mountRoom(target, node, mode, mode === 'single' ? back : null),
    }),
    badge: mode === 'single' ? 'Separate run from input D' : 'Two meetings',
    note:
      mode === 'kit'
        ? 'Each step runs a round of kit contacts. Y marks a merge. Open Run details for the individual leaves.'
        : 'Step one contact at a time. A lone marble in a barrel waits. Change the order to see who waits first.',
  };
}
const relay = {
  build: (run) => makeRelay(run.input[0]),
  adapter: ({component}) => ({umc: roomMap(component, 'relay'), native: roomMap(component, 'kit')}),
  copy: [
    '10 · Shared memory',
    'Shared bit · Two barrels',
    'Barrel 2 releases C only after B flips D. On Blind, X1 separates the pair. C goes to Barrel 2. B flips D and reaches Barrel 2 through S0 or S1. X2 sends C out at 2 and B home. On Branch, C flips D and exits at the new value. Each meeting has its own barrel, so neither marble needs a phase rocker.',
    'Step through Blind. Try B first, then C first. When can the second barrel tip?',
    'If a helper misses Barrel 2, C cannot leave. If it misses Barrel 1 on the way back, the next Blind cannot start.',
  ],
};

function powered(context) {
  const installation = roomSessions(context, {
    ...context.component.installation,
    layout: context.option,
    inventory: context.variant?.inventory && (() => context.variant.inventory(context.input)),
  });
  return {...installation, inside: roomMap(context.component, 'single')};
}

function roomSessions({component, graph}, {input, layout, inventory, note}) {
  let installation;
  const inspect = () =>
    (installation ??= import('../room-installation.mjs').then(({inspectInstallation}) =>
      inspectInstallation(input, layout, component.id),
    ));
  const start = (host, semantic) => component.render(host, {
    renderer: (node, target) => roomBench(target, input, semantic, layout, node),
  });
  return {
    native: {
      ...session((host) => start(host, true)),
      inspect: inventory
        ? {
            ...graph,
            label: 'Inspect original wiring',
            note: 'Open Structure for the installed tracks and shared returns.',
          }
        : graph,
      note,
    },
    physics: session((host) => start(host, false), true),
    resolve: async () => (await inspect()).node,
    report: async () => (await inspect()).report,
    inventory,
  };
}

const [readFlip, decrement, shared] = rfLessons.map(projected);
const entries = [
  chapter('direct-loop', 'One-Bit Loop', {adapter: placed}),
  chapter('direct-bit', 'Bit', {adapter: placed}),
  mechanism('merge', 'Merge'),
  chapter('simple-loop', 'Loop', {option: load, adapter: placed, assembly: simpleExperiment, standalone: true}),
  chapter('direct-counter', 'Two-bit counter', {adapter: placed}),
  chapter('direct-inc', 'INC', {adapter: placed}),
  chapter('direct-dec', 'DEC', {adapter: placed}),
  chapter('direct-problem', 'Why DECJZ needs a repair', {adapter: placed}),
  mechanism('barrel', 'Barrel'),
  mechanism('magnetic', 'Magnetic sorter'),
  chapter('direct-shared', 'Shared bit', {
    adapter: powered, option: layout,
    variants: {relay, shared: {inventory: input => jointCore(input, swappedTopology)}},
  }),
  readFlip, decrement,
  chapter('direct-decjz', 'DECJZ', {adapter: connected}),
  chapter('direct-bidirectional', 'Shared INC / DEC'),
  chapter('direct-fixed-counter', 'Shared INC / DECJZ'),
  shared,
];

export const catalog = new Map(entries.map(entry => [entry.id, entry]));
for (const [id, copy] of Object.entries(content)) {
  if (catalog.has(id)) continue;
  catalog.set(id, {
    id, copy, name: 'Program · ' + id.toUpperCase(), group: 'Programs · MarbleC to VTech',
  });
}
