import {compile} from './topology.js';
import {leaf, compose, unplace, startAt} from './assembly.js';
import {interpret} from './wiring.js';
import {fromFrames, portContract} from './ports.js';
import {elevationIssues} from './elevation.js';
function freeze(value) {
  if (value && typeof value === 'object') {
    Object.values(value).forEach(freeze);
    Object.freeze(value);
  }
  return value;
}

const views = new WeakMap();
const empty = Object.freeze([]);

function interfaceOf(node) {
  if (Object.isFrozen(node) && node.inputs && node.outputs && node.inputTypes && node.outputTypes)
    return node;
  if (node.ports) return fromFrames(node.ports);
  const {inputs = [], outputs = [], inputTypes, outputTypes} = node;
  return portContract({inputs, outputs, inputTypes, outputTypes});
}

// A shallow projection. Reading a port must never instantiate a lazy subtree,
// open a physics world or copy the retained state of a live session.
function describe(subject) {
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
    lessonId: node.lessonId, probe: node.probe, presentation: node.presentation ?? part.presentation,
    fixture: part.fixture, subdivisions: part.subdivisions,
    get children() { return node.children ?? empty; },
    get wires() { return node.wires ?? empty; },
    get composite() { return this.children.length > 0; },
    get level() { return node.level ?? 0; },
    capabilities: Object.freeze({
      semantic: typeof node.session === 'function' || typeof node.semantic === 'function',
      get physical() {
        // Check implementations lazily. Placement and frame agreement still
        // belong to the installation, which can reject the assembled model.
        return physical ??= typeof part.physical === 'function'
          ? part.physicalSupported === true
          : !!node.children?.length && node.children.every(c => describe(c).capabilities.physical);
      },
    }),
  });
  views.set(view, view);
  if (Object.isFrozen(subject) && Object.isFrozen(node)) views.set(subject, view);
  return view;
}

// A reusable definition. Runtime state belongs to an execution, not this object.
export class Component {
  // The same structural contract admits a semantic-only leaf or a whole board.
  static leaf = leaf;
  static compose = compose;
  static unplace = unplace;
  static startAt = startAt;
  static interpret = interpret;
  static compile = compile;
  static describe = describe;

  // Installation may change geometry, while the public protocol stays fixed.
  static assertInterface(expected, actual) {
    const a = describe(expected), b = describe(actual);
    if (a.id !== b.id) throw Error('Installation changed id');
    for (const side of ['input', 'output']) {
      const ports = side + 's', types = side + 'Types';
      if (a[ports].length !== b[ports].length || a[ports].some((p,i) => p !== b[ports][i]))
        throw Error('Installation changed ' + ports);
      for (const port of a[ports]) {
        const left = a[types][port], right = b[types][port];
        if (left.length !== right.length || left.some(t => !right.includes(t)))
          throw Error('Installation changed ' + types + ' at ' + port);
      }
    }
  }

  constructor({
    name, ports, evidence, expectedDuration, semantic, physical,
    initialState = null, lattice = null, physicalSupported = true, elevation = 'level',
    subdivisions = 4, fixture = null, presentation = {},
  }) {
    if (!name || typeof semantic !== 'function' || typeof physical !== 'function') {
      throw new Error('Component requires a name and both implementations');
    }
    for (const port of Object.values(ports)) {
      if (!['input', 'output'].includes(port.direction) ||
          !Array.isArray(port.position) || port.position.length !== 3 ||
          !port.position.every(Number.isFinite)) throw new Error('Invalid port');
    }
    if (!Number.isFinite(expectedDuration) || expectedDuration < 0) throw new Error('Invalid expected duration');
    if (!Number.isSafeInteger(subdivisions) || subdivisions < 1) throw Error('Invalid subdivisions');
    this.subdivisions = subdivisions;
    this.fixture = freeze(structuredClone(fixture));
    this.presentation = freeze(structuredClone(presentation));
    this.level = 0; // Primitive; assemblies derive their level from children.
    this.initialState = freeze(structuredClone(initialState));
    this.lattice = freeze(structuredClone(lattice));
    if (!['level','rise','fall'].includes(elevation)) throw new Error('Invalid elevation rule');
    this.elevation = elevation;
    this.elevationIssues = freeze(elevationIssues({name,ports,elevation,evidence}));
    this.physicalSupported = physicalSupported && this.elevationIssues.length === 0;
    this.expectedDuration = expectedDuration; // seconds at semantic speed 1
    this.name = name;
    this.ports = freeze(structuredClone(ports));
    Object.assign(this, fromFrames(this.ports));
    this.evidence = freeze(structuredClone(evidence));
    this.semantic = semantic;
    this.physical = physical;
    Object.freeze(this);
  }

  instantiate(id, {position = [0, 0, 0], yaw = 0} = {}) {
    if (typeof id !== 'string' || !/^[a-zA-Z0-9_-]+$/.test(id)) throw new Error('Invalid instance ID');
    if (!Array.isArray(position) || position.length !== 3 || !position.every(Number.isFinite)) throw new Error('Invalid instance position');
    if (!Number.isFinite(yaw)) throw new Error('Invalid yaw');
    return Object.freeze({id, component: this, yaw, position: Object.freeze([...position])});
  }
}
