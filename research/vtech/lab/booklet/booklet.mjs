import {makeRelay} from './relay/model.mjs';
import {mountRoom} from './relay/view.mjs';
import {boardCore} from './connected/contract.mjs';
import {jointCore, swappedTopology} from './joint-room/contract.mjs';
import {typeLabels} from './library/materials.mjs';
// The book chooses examples and supplies backends. It never edits a component's wiring.
import {content, mechanismText} from './reader-content.mjs';
import {describe} from './library/index.mjs';
import {VTechBuilder} from './library/physical-plan.mjs';
import {simpleExperiment} from './loop/simple.mjs';
import {boardRun, boardProjection} from './board-run.mjs';
import {bench, ordinaryView} from './bench.mjs';
import {createMechanismView} from './mechanisms/view.mjs';
import {roomBench} from './room-bench.mjs';
import {layersFor, explainPhysics} from './availability.mjs';
import {references} from './references.mjs';
import {drawDirectDiagram} from './diagram.mjs';
import {annotations, optimization} from './component-info.mjs';
import {upperTraces} from './reader-model.mjs';
import {rfLessons, mountRF} from './rf-reader.mjs';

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
const lessons = [
  ['direct-loop', 'One-Bit Loop'],
  ['direct-bit', 'Bit'],
  ['merge', 'Merge'],
  ['simple-loop', 'Loop', load, placed, simpleExperiment],
  ['direct-counter', 'Two-bit counter'],
  ['direct-inc', 'INC'],
  ['direct-dec', 'DEC'],
  ['direct-problem', 'Why DECJZ needs a repair'],
  ['barrel', 'Barrel'],
  ['magnetic', 'Magnetic sorter'],
  ['direct-shared', 'Shared bit', layout, powered],
  ['direct-decjz', 'DECJZ', null, connected],
  ['direct-bidirectional', 'Shared INC / DEC'],
  ['direct-fixed-counter', 'Shared INC / DECJZ'],
];
export const catalog = new Map();
for (const [id, name, option, adapter, assembly] of lessons) {
  if(id==='direct-decjz') for(const spec of rfLessons.slice(0,2)) addRF(spec);
  catalog.set(id, {
    id,
    name,
    option,
    copy: mechanismText[id] ?? content[id],
    group: 'Components · UMC and VTech',
    adapter: adapter ?? (mechanismText[id] ? device : undefined),
    assembly,
    standalone: !!mechanismText[id] || !!assembly,
    query: mechanismText[id] ? 'mechanism' : 'lesson',
  });
}
addRF(rfLessons[2]);
function addRF(spec) {
  const label = spec.id==='rf-bit' ? 'Initial XY poses' : spec.id==='rf-decjz' ? 'Initial BX BY AX AY poses' : 'Initial T P Q pose pairs';
  catalog.set(spec.id, {id:spec.id,name:spec.name,copy:spec.copy,group:'Components · UMC and VTech',
    standalone:true,query:'lesson',component:spec.make,
    option:{id:spec.id+'-poses',query:'poses',label,options:spec.poses.map(p=>[p,p])},
    adapter:({component,option})=>{
      const wiring={umc:{host:'inside-window',mount:host=>mountRF(host,component,spec,'umc'),badge:'Component wiring',note:'Follow the named component ports.'},
        native:{host:'transport',mount:host=>mountRF(host,component,spec,'native'),note:'Follow the actual leaf contacts. Both semantic views use the same connected interpreter.'}};
      if(spec.id!=='rf-bit')return wiring;
      const word=Number(option[0])+2*Number(option[1]);
      const trial=roomSessions({input:word,component,graph:null},{layout:'rf-connected',note:'Experimental connected RF-bit. The Merge and return adapters do not yet match measured stock parts.'});
      return {...wiring,physics:trial.physics,resolve:trial.resolve,report:trial.report};
    }
  });
}
for (const [id, copy] of Object.entries(content))
  if (!catalog.has(id))
    catalog.set(id, {
      id,
      copy,
      name: 'Program · ' + id.toUpperCase(),
      group: 'Programs · MarbleC to VTech',
    });

function circuit(run) {
  const placed = run.net.kind === 'ordinary-rockers';
  const small = !!run.lesson.direct && run.n.initial.length <= 2;
  return {
    host: 'lower-window',
    badge: placed ? 'M-08' : 'Switch model',
    microscope: !placed,
    diagram: small ? (host, ...args) => drawDirectDiagram(host, run, ...args) : null,
    stock: placed ? (host) => ordinaryView(host, boardProjection(run.net.assembly)) : null,
    note: placed
      ? 'Each rocker retains one bit. A step marks one outlet.'
      : 'Inspect each switch contact and pending helper. UMC independently checks completed crossings.',
  };
}
const source = {
  host: 'upper-window',
  badge: 'Source',
  note: 'MarbleC runs independently. Its final state is checked against the Marbly execution.',
};
const isa = {
  host: 'upper-window',
  badge: 'Instructions',
  note: 'The Marbly interpreter runs the compiled listing. The circuit checks every instruction boundary.',
};

// Adapters supply sessions, never chapter markup. The same projection can
// have its own solver or share a camera across independent executions.
function session(mount, physical = false) {
  return {
    host: physical ? 'physics-note' : 'transport',
    mount: (host) => mount(physical ? host.querySelector('#physical-scope') : host),
  };
}

function device({id, component}) {
  const surface = {
    host: 'mechanism',
    key: 'device',
    mount: (host) => createMechanismView(id, host, component),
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

function placed({id, component, input, run, assembly, graph}) {
  const builder = new VTechBuilder(component);
  const start = (host, mode) =>
    bench(host, boardRun(run?.lesson.direct ?? id, input, mode, {builder, assembly}));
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
    layout: 'connected',
    inventory: () => boardCore(context.input),
    note: 'Prepare places one B in each barrel. Run sends one C through the board.',
  });
}

function roomMap(component, mode) {
  return {
    host: mode === 'kit' ? 'transport' : 'inside-window',
    key: 'map-' + mode,
    mount: (host, back) => mountRoom(host, component, mode, mode === 'single' ? back : null),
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
catalog.get('direct-shared').variants = {relay};

function powered(context) {
  const shared = context.option === 'shared';
  const installation = roomSessions(context, {
    layout: context.option,
    inventory: shared ? () => jointCore(context.input, swappedTopology) : undefined,
    note: 'Blind uses the returns. Branch goes straight to D. Both retain the same B.',
  });
  return {...installation, inside: roomMap(context.component, 'single')};
}

function roomSessions({input, component, graph}, {layout, inventory, note}) {
  let installation;
  const inspect = () =>
    (installation ??= import('./room-installation.mjs').then(({inspectInstallation}) =>
      inspectInstallation(input, layout),
    ));
  const start = (host, semantic) => roomBench(host, input, semantic, layout, component);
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

export function lessonFor(entry, run, option, root) {
  const {id} = entry;
  const assembly = entry.assembly?.() ?? run?.net.assembly;
  const variant = entry.variants?.[option];
  const component = entry.component?.(option) ?? variant?.build(run) ?? root ?? describe(run, id, assembly);
  const traces = run ? upperTraces(run) : {};
  const graph = run && circuit(run);
  const input = run?.input[0] ?? option;
  const adapter = variant?.adapter ?? entry.adapter ?? (assembly ? placed : null);
  const {
    native = graph,
    umc,
    inside,
    physics,
    resolve,
    inventory,
    report,
  } = adapter?.({id, component, run, input, option, assembly, graph}) ?? {};
  const layers = {};
  if (traces.source) layers.source = source;
  if (traces.isa) layers.isa = isa;
  if (graph || umc)
    layers.umc = umc ?? {
      inside,
      ...graph,
      stock: null,
      badge: 'Wiring',
      note: 'Step advances one crossing. The contact model checks every completed crossing.',
    };
  layers.native = {...native, badge: 'Leaf transitions'};
  if (physics)
    layers.physics = {
      ...physics,
      badge: 'Candidate physics',
      note: 'Gravity and contacts determine the motion. Stock dimensions remain unverified.',
    };
  const available = layersFor(layers);
  // The interface is always inspectable. Only a runnable adapter earns a
  // simulation. Keep the missing layer separate from every live surface.
  if (available.physics === 'open')
    layers.physics = {
      host: 'physics-note',
      badge: 'Assembly open',
      missing: true,
      note: 'No connected physics assembly is available for this component.',
    };
  const [kicker, title, idea, prompt, failure] = variant?.copy ?? entry.copy;
  const example = {
    word: run?.input[0],
    inlet: run?.input[1],
    material: entry.assembly ? option : undefined,
  };
  let evidence;
  return {
    id,
    run,
    component,
    traces,
    available,
    layers,
    kicker,
    title,
    idea,
    failure,
    prompt: entry.option?.prompt?.[option] ?? prompt,
    references: references(id, run, option),
    optimization: report ?? (() => optimization(component, id)),
    inspection: {resolve, describe: annotations, example},
    start: entry.option?.start?.[option] ?? (layers.source ? 'source' : physics ? 'physics' : umc ? 'umc' : 'native'),
    evidence: () =>
      (evidence ??= explainPhysics(inventory?.() ?? component, available.physics === 'candidate')),
  };
}
