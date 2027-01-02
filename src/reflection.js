import {fromFrames, portContract} from './ports.js';

const views = new WeakMap();
// A separately installable child is not an automatically connected physical
// layout. A composite needs placements for every leaf or its own installer.
function hasPlacement(node) {
  if (node.physicalSupported === false) return false;
  if (node.placement) return describe(node.placement).capabilities.physical;
  return !!node.children?.length && node.children.every(hasPlacement);
}
const empty = Object.freeze([]);

function interfaceOf(node) {
  if (Object.isFrozen(node) && node.inputs && node.outputs && node.inputTypes && node.outputTypes)
    return node;
  if (node.ports) return fromFrames(node.ports, node);
  const {inputs = [], outputs = [], inputTypes, outputTypes} = node;
  return portContract({inputs, outputs, inputTypes, outputTypes});
}

// A shallow projection. Reading a port must never instantiate a lazy subtree,
// open a physics world or copy the retained state of a live session.
export function describe(subject) {
  if (!subject || typeof subject !== 'object') throw TypeError('Expected a component');
  if (views.has(subject)) return views.get(subject);
  const node = subject.component ?? subject;
  const part = node.placement?.component ?? node;
  const ports = interfaceOf(node);
  let physical;
  const view = Object.freeze({
    id: subject.id ?? node.id ?? node.name,
    kind: node.kind ?? node.name,
    inputs: ports.inputs, outputs: ports.outputs,
    inputTypes: ports.inputTypes, outputTypes: ports.outputTypes,
    inletLabels: node.inletLabels, typeLabels: node.typeLabels,
    state: node.state, transition: node.transition, label: node.label,
    geometry: node.geometry ?? part.evidence?.source,
    limits: node.limits ?? part.evidence?.scope, source: node.source,
    lessonId: node.lessonId, probe: node.probe ?? part.probe, presentation: node.presentation ?? part.presentation,
    stockProfile: node.stockProfile ?? part.stockProfile,
    fixture: part.fixture, subdivisions: part.subdivisions,
    installation: node.installation, optimization: node.optimization ?? part.optimization,
    get children() { return node.children ?? empty; },
    get wires() { return node.wires ?? empty; },
    get composite() { return this.children.length > 0; },
    get level() { return node.level ?? 0; },
    capabilities: Object.freeze({
      transfer: typeof (node.transfer ?? part.transfer) === 'function',
      semantic: typeof node.session === 'function' || typeof node.semantic === 'function',
      boundary: typeof node.render === 'function',
      installationView: typeof node.display === 'function',
      mount: typeof node.mount === 'function' && node.physicalSupported !== false,
      get physical() {
        // Check implementations lazily. Placement and frame agreement still
        // belong to the installation, which can reject the assembled model.
        if (node.physicalSupported === false) return false;
        if (typeof node.install === 'function') return true;
        return physical ??= typeof part.physical === 'function'
          ? part.physicalSupported === true
          : !!node.children?.length && node.children.every(hasPlacement);
      },
    }),
  });
  views.set(view, view);
  if (Object.isFrozen(subject) && Object.isFrozen(node)) views.set(subject, view);
  return view;
}

// Installation may change geometry, while the public protocol stays fixed.
export function assertInterface(expected, actual) {
  const a = describe(expected);
  // A wrong socket can also leave an orphaned type declaration. Report the
  // changed socket first, before interpreting the replacement's metadata.
  const boundary = actual?.inputs && actual?.outputs ? actual : describe(actual);
  if (a.id !== boundary.id) throw Error('Installation changed id');
  for (const ports of ['inputs', 'outputs']) {
    const names = boundary[ports];
    if (!Array.isArray(names) || a[ports].length !== names.length || a[ports].some((p,i) => p !== names[i]))
      throw Error('Installation changed ' + ports);
  }
  const b = describe(actual);
  for (const side of ['input', 'output']) {
    const types = side + 'Types';
    for (const port of a[side + 's']) {
      const left = a[types][port], right = b[types][port];
      if (left.length !== right.length || left.some(t => !right.includes(t)))
        throw Error('Installation changed ' + types + ' at ' + port);
    }
  }
}
