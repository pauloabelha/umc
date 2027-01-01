export {catalog} from './library/lessons.mjs';
import {describe} from './library/index.mjs';
import {boardProjection} from './board-run.mjs';
import {ordinaryView} from './bench.mjs';
import {layersFor, explainPhysics} from './availability.mjs';
import {references} from './references.mjs';
import {drawDirectDiagram} from './diagram.mjs';
import {annotations, optimization} from './component-info.mjs';
import {upperTraces} from './reader-model.mjs';

function circuit(run) {
  const placed = !!run.net.assembly;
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

// A component can be inspected outside the catalog. No name, mode switch
// or pre-existing fixture is required to display its public contract.
function boundary(component) {
  return {
    host: 'transport',
    note: component.transition,
    mount(host) {
      const figure = component.render(host);
      return {dispose: () => figure.remove?.()};
    },
  };
}

// An uncatalogued installation owns its view. Keep its DOM isolated so a
// slow dynamic import cannot replace a newer lesson after navigation.
function installation(component) {
  const {capabilities} = component.describe();
  if (!capabilities.installationView || !capabilities.physical) return;
  return {
    host: 'physics-note',
    mount(host) {
      const scope = host.querySelector('#physical-scope');
      const target = scope.ownerDocument.createElement('div');
      scope.replaceChildren(target);
      let closed = false, view;
      const ready = Promise.resolve().then(() => {
        if (!closed) return component.render(target, {view: 'installation'});
      }).then(result => {
        if (closed) result?.dispose?.();
        else view = result;
      }).catch(error => {
        if (!closed) target.textContent = 'Unavailable · ' + error.message;
      });
      return {
        ready,
        pause: () => view?.pause?.(),
        dispose() {
          if (closed) return;
          closed = true;
          view?.dispose?.();
          target.remove();
        },
      };
    },
  };
}

export function lessonFor(entry, run, option, root) {
  const {id} = entry;
  const assembly = entry.assembly?.() ?? run?.net.assembly;
  const variant = entry.variants?.[option];
  const supplied = entry.component?.(option) ?? variant?.build?.(run) ?? root ?? describe(run, id, assembly);
  const component = supplied.definition();
  const traces = run ? upperTraces(run) : {};
  const graph = run && circuit(run);
  const input = run?.input[0] ?? option;
  const adapter = variant?.adapter ?? entry.adapter;
  const {
    native = graph ?? boundary(component),
    umc,
    inside,
    physics = installation(component),
    resolve,
    inventory,
    report,
  } = adapter?.({id, variant, component, run, input, option, assembly, graph}) ?? {};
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
  const [kicker, title, idea, prompt, failure] = variant?.copy ?? entry.copy ??
    ['', component.kind ?? component.id, component.transition, '', component.limits];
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
    references: references(id, run, option, component.presentation?.publication),
    optimization: report ?? (() => optimization(component, id)),
    inspection: {resolve, describe: annotations, example},
    start: entry.option?.start?.[option] ?? (layers.source ? 'source' : physics ? 'physics' : umc ? 'umc' : 'native'),
    evidence: () =>
      (evidence ??= explainPhysics(inventory?.() ?? component, available.physics === 'candidate')),
  };
}
