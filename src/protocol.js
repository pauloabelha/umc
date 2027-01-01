// Shared by semantic definitions, physical parts and placements. Each method
// consumes the public contract. Sessions, DOM nodes and worlds belong to callers.
import {describe, assertInterface} from './reflection.js';
import {compile} from './topology.js';
import {compileMechanics} from './mechanics/contract.js';
import {transitionCases} from './transition-table.js';
import {componentFigure} from './component-figure.js';

export class ComponentProtocol {
  definition() { return this; }
  describe() { return describe(this); }
  compile(options) { return compile(this, options); }
  semantic(state) { return this.definition().session(state); }
  timed(model, options) { return compileMechanics(this, model, options); }
  transitionTable(mode) { return transitionCases(this.definition(), mode); }

  // A marker session and its physical realization can share the same
  // admission controls. A setup inlet is private to the installation.
  admissions(rig) {
    if (typeof rig?.drop !== 'function' || typeof rig.canDrop !== 'function')
      throw Error('Missing physical admission contract');
    if (rig.component) assertInterface(this, rig.component);
    const {inputs, inputTypes, probe} = this.describe();
    const {request, setup} = probe ?? {};
    const accepts = (port, material) => inputs.includes(port) &&
      inputTypes[port].includes(material) && rig.canDrop(material, port);
    const canPrepare = () => !!setup && rig.canDrop(setup.material, setup.port);
    return Object.freeze({
      canPrepare,
      prepare() {
        if (!canPrepare()) throw Error('Preparation unavailable');
        return rig.drop(setup.material, setup.port);
      },
      allowed: (material = request) => inputs.filter(port =>
        material === undefined ? inputTypes[port].some(m => accepts(port, m)) : accepts(port, material)),
      send(port, material = request) {
        if (!inputs.includes(port)) throw Error('Unknown inlet ' + port);
        if (!accepts(port, material)) throw Error('Not ready for ' + material + ' at ' + port);
        return rig.drop(material, port);
      },
    });
  }

  async physics(options) {
    const {openPhysical} = await import('./installation.js');
    return openPhysical(this.definition(), options);
  }

  render(host, options = {}) {
    const {renderer, view = 'boundary', record} = options;
    if (renderer) return renderer(this, host, options);
    if (view !== 'boundary') {
      if (!this.display) throw Error('Unsupported component view: ' + view);
      return this.display(this, host, options);
    }
    const figure = componentFigure(this, record);
    if (host) host.replaceChildren(figure);
    return figure;
  }
}
