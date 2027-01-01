import {compile} from './topology.js';
import {leaf, compose, unplace, startAt} from './assembly.js';
import {interpret} from './wiring.js';
import {fromFrames, assertMaterial, materials} from './ports.js';
import {ComponentProtocol} from './protocol.js';
import {describe, assertInterface} from './reflection.js';
import {Circuit} from './circuit.js';
import {elevationIssues} from './elevation.js';
function freeze(value) {
  if (value && typeof value === 'object') {
    Object.values(value).forEach(freeze);
    Object.freeze(value);
  }
  return value;
}

// A primitive or a placement can also run as a one-leaf definition. Delay
// that projection until a caller requests a session, a table or a world.
const projections = new WeakMap();
function project(subject) {
  if (!projections.has(subject)) {
    const instance = subject.component ? subject : subject.instantiate(subject.id);
    projections.set(subject, new Circuit([instance]).contract({single: true}));
  }
  return projections.get(subject);
}

class Placement extends ComponentProtocol {
  definition() { return project(this); }
}

// A reusable definition. Runtime state belongs to an execution, not this object.
export class Component extends ComponentProtocol {
  // The same structural contract admits a semantic-only leaf or a whole board.
  static leaf = leaf;
  static compose = compose;
  static unplace = unplace;
  static startAt = startAt;
  static interpret = interpret;
  static compile = compile;
  static describe = describe;

  static assertInterface = assertInterface;

  definition() { return project(this); }

  constructor({
    name, ports, evidence, expectedDuration, semantic, physical, inputTypes, outputTypes,
    initialState = null, lattice = null, physicalSupported = true, elevation = 'level',
    subdivisions = 4, fixture = null, transfer, presentation = {}, probe, optimization, stockProfile,
  }) {
    super();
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
    if (transfer !== undefined && typeof transfer !== 'function') throw Error('Invalid physical transfer');
    // A spread copy may replace ports, shape or dynamics. It must opt back into a profile.
    Object.defineProperty(this, 'transfer', {value: transfer});
    this.subdivisions = subdivisions;
    this.stockProfile = stockProfile;
    this.probe = freeze(structuredClone(probe));
    this.optimization = freeze(structuredClone(optimization));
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
    this.id = /^[a-zA-Z0-9_-]+$/.test(name) && !Object.hasOwn(Object.prototype, name) ? name : 'part';
    this.ports = freeze(structuredClone(ports));
    const boundary = fromFrames(this.ports, {inputTypes, outputTypes});
    this.inputs = boundary.inputs;
    this.outputs = boundary.outputs;
    // A factory can derive a new part with {...part, ports}. Generated default
    // types follow the new frames. Explicit restrictions must be carried over.
    Object.defineProperties(this, {
      inputTypes: {value: boundary.inputTypes, enumerable: inputTypes !== undefined},
      outputTypes: {value: boundary.outputTypes, enumerable: outputTypes !== undefined},
    });
    this.evidence = freeze(structuredClone(evidence));
    // Preserve the single-passage API for the circuit interpreter.
    this.semantic = function(request) {
      if (!request?.marble) return this.definition().session(request);
      const {input, marble} = request;
      if (this.inputTypes[input]?.length < materials.length) assertMaterial(this.inputTypes, input, marble.material);
      const result = semantic.call(this, request);
      if (this.outputTypes[result.output]?.length < materials.length)
        assertMaterial(this.outputTypes, result.output, result.marble?.material);
      return result;
    };
    this.physical = physical;
    Object.freeze(this);
  }

  instantiate(id, {position = [0, 0, 0], yaw = 0} = {}) {
    if (typeof id !== 'string' || !/^[a-zA-Z0-9_-]+$/.test(id)) throw new Error('Invalid instance ID');
    if (!Array.isArray(position) || position.length !== 3 || !position.every(Number.isFinite)) throw new Error('Invalid instance position');
    if (!Number.isFinite(yaw)) throw new Error('Invalid yaw');
    return Object.freeze(Object.assign(new Placement(), {id, component: this, yaw, position: Object.freeze([...position])}));
  }
}
