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

const layout = {
  id: 'room-layout',
  query: 'returns',
  label: 'Return layout. Changing resets the simulation',
  options: [
    ['reference', '58 wheels'],
    ['compact', '19 · prototype'],
  ],
};
const load = {
  id: 'load-material',
  label: 'Type',
  options: Object.entries(typeLabels),
};
const lessons = [
  ['direct-bit', 'Bit'],
  ['simple-loop', 'Loop', load],
  ['direct-loop', 'One-Bit Loop'],
  ['direct-counter', 'Two-bit counter'],
  ['direct-inc', 'INC'],
  ['direct-dec', 'DEC'],
  ['direct-problem', 'Why DECJZ needs a repair'],
  ['merge', 'Merge'],
  ['barrel', 'Barrel'],
  ['magnetic', 'Magnetic sorter'],
  ['direct-shared', 'Shared bit', layout],
  ['direct-decjz', 'DECJZ'],
  ['direct-bidirectional', 'Shared INC / DEC'],
  ['direct-fixed-counter', 'Shared INC / DECJZ'],
];
export const catalog = new Map();
for (const [id, name, option] of lessons)
  catalog.set(id, {
    id,
    name,
    option,
    copy: mechanismText[id] ?? content[id],
    group: 'Components · UMC and VTech',
    standalone: !!mechanismText[id] || option === load,
    query: mechanismText[id] ? 'mechanism' : 'lesson',
  });
for (const [id, copy] of Object.entries(content))
  if (!catalog.has(id))
    catalog.set(id, {
      id,
      copy,
      name: 'Program · ' + id.toUpperCase(),
      group: 'Programs · MarbleC to VTech',
    });

async function installedRoom(bit, layout) {
  const [{installRoom}, {poweredRoom}] = await Promise.all([
    import('./room-installation.mjs'),
    import('./library/powered.mjs'),
  ]);
  const rig = await installRoom(bit, layout);
  try {
    return poweredRoom(bit, rig.routes);
  } finally {
    rig.dispose();
  }
}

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

// Both modes of an isolated device share one camera and distinct live states.
function device(id, physical, component) {
  return {
    host: 'mechanism',
    key: 'device',
    mount: (host) => createMechanismView(id, host, component),
    activate: (view) => view.show(physical),
  };
}
function session(mount, physical = false) {
  return {
    host: physical ? 'physics-note' : 'transport',
    mount: (host) => mount(physical ? host.querySelector('#physical-scope') : host),
  };
}

export function lessonFor(entry, run, option, root) {
  const {id} = entry;
  const assembly = entry.option === load ? simpleExperiment() : run?.net.assembly;
  const component = root ?? describe(run, id, assembly);
  const builder = new VTechBuilder(component);
  const traces = run ? upperTraces(run) : {};
  const available = layersFor(id, run, traces);
  const graph = run && circuit(run);
  const layers = {};
  if (traces.source) layers.source = source;
  if (traces.isa) layers.isa = isa;
  if (graph)
    layers.umc = {
      ...graph,
      stock: null,
      badge: 'Wiring',
      note: 'Step advances one crossing. The contact model checks every completed crossing.',
    };
  let native = graph,
    physics,
    resolve;
  const input = run?.input[0] ?? option;
  const example = {
    word: run?.input[0],
    inlet: run?.input[1],
    material: entry.option === load ? option : undefined,
  };
  if (assembly) {
    const kind = run?.lesson.direct ?? id;
    const start = (host, mode) => bench(host, boardRun(kind, input, mode, {builder, assembly}));
    if (!component.outputs.length)
      native = {
        ...session((host) => start(host, 'semantic')),
        badge: 'Port by port',
        note: 'One marble circulates. Each step marks the next contact along the return.',
      };
    physics = session((host) => start(host, 'physics'), true);
  } else if (entry.option === layout) {
    const start = (host, semantic) => roomBench(host, input, semantic, option, component);
    native = {
      ...session((host) => start(host, true)),
      badge: 'Port by port',
      inspect: graph,
      note: 'Blind uses the returns. Branch goes straight to D. Both retain the same B.',
    };
    physics = {...session((host) => start(host, false), true), inventory: true};
    resolve = () => installedRoom(input, option);
  } else if (entry.standalone) {
    native = {
      ...device(id, false, component),
      badge: 'Leaf transitions',
      note: 'A step executes a local component transition.',
    };
    physics = device(id, true, component);
  }
  layers.native = native;
  if (physics)
    layers.physics = {
      ...physics,
      badge: id === 'direct-problem' ? 'DEC · candidate' : 'Candidate physics',
      note: 'Gravity and contacts determine the motion. Stock dimensions remain unverified.',
    };
  if (Boolean(physics) !== (available.physics === 'candidate'))
    throw Error('Missing or unlisted physics adapter for ' + id);
  const [kicker, title, idea, prompt, failure] = entry.copy;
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
    prompt:
      entry.option === layout && option === 'compact'
        ? 'Which requests bring the same helper back to the barrel?'
        : prompt,
    references: references(id, run),
    optimization: () => optimization(component, id),
    inspection: {resolve, describe: annotations, example},
    start: layers.source
      ? 'source'
      : physics?.host === 'physics-note' && !resolve && id !== 'direct-problem'
        ? 'physics'
        : layers.umc
          ? 'umc'
          : 'native',
    evidence: (host, navigate, inspect) => explainPhysics(host, id, run, navigate, inspect),
  };
}
