import {sampledCenterCell} from './active-cell.js';
import {SemanticExecution} from './semantic-execution.js';
import {openSampler} from './physical-sampler.js';
import {hingeObserver} from './physical-observer.js';

export async function createSession(experiment, mode, {client} = {}) {
  if (mode === 'semantic') return semanticSession(experiment);
  return physicalSession(experiment, await openSampler(experiment, mode, client));
}

function semanticSession({instance, circuit, marble, input, entry, lapComponent}) {
  const execution = new SemanticExecution(circuit, [{
    marble: {id: marble.id}, component: instance.id, radius: marble.radius, input,
  }]);
  let closed = false;
  const present = ({marbles, results, componentStates, nextEventTime}) => {
    const laps = entry.closed ? execution.completedPassages(marble.id, lapComponent ?? circuit.instances.at(-1).id) : 0;
    return {
      current: {...marbles[0], cellSource:'semantic', laps},
      result: results[0] ?? null, componentStates, marbles, nextEventTime,
    };
  };
  return {
    snapshot: () => present(execution.snapshot()),
    reenterMarble() {
      if (closed) throw Error('Session closed');
      return present(execution.reenterMarble(marble.id, instance.id, input));
    },
    componentState: id => execution.componentState(id),
    traceEvents: options => execution.traceEvents(options),
    traceText: options => execution.traceText(options),
    locateMarble: (id, time) => execution.locateMarble(id, time),
    marbleHistory: (id, options) => execution.marbleHistory(id, options),
    occupants: component => execution.occupants(component),
    async step() {
      if (closed) throw Error('Session closed');
      return present(execution.step());
    },
    async dispose() { closed = true; },
  };
}

function physicalSession(experiment, sampler) {
  const {instance, circuit, observe} = experiment;
  const states = hingeObserver(circuit);
  const cellSize = (circuit.lattice?.cellSize ?? 0) * circuit.scale;
  let current = {...sampler.initial, component:instance.id}, result = null, closed = false;
  const snapshot = () => structuredClone({
    current: {...current, cellSource:'physical', cell:result ? null : sampledCenterCell(current.position, cellSize)},
    result, marbles: [], nextEventTime: null, componentStates: states(current.mechanisms),
  });
  return {
    snapshot,
    async reenterMarble() {
      if (closed || result?.status !== 'exited') throw Error('Only an exited marble can be reintroduced');
      current = {...await sampler.release(), component:instance.id};
      result = null;
      if (experiment.resetObservation) experiment.resetObservation(current.time);
      else observe.reset?.(current.time);
      return snapshot();
    },
    async step() {
      if (closed) throw Error('Session closed');
      if (result) return snapshot();
      for (const sample of await sampler.advance()) {
        sample.component = current.component;
        result = observe(current, sample);
        if (result) sample.component = null;
        current = sample;
        if (result) break;
      }
      return snapshot();
    },
    async dispose() {
      if (closed) return;
      closed = true;
      await sampler.dispose();
    },
  };
}
