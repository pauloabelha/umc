import {playback} from './controls.mjs';
import {componentFigure} from './component-figure.mjs';
import {pendingSockets, stateReader} from './library/table.mjs';

// Local experiment for any selected node. Concrete mechanisms and the
// parent lesson never participate. Inputs are admitted once per request.
export function componentRun(node, info, example) {
  const host = document.createElement('div');
  host.className = 'component-run';
  const frame = document.createElement('div');
  const controls = document.createElement('div');
  const status = document.createElement('output');
  status.setAttribute('aria-live', 'polite');
  const read = stateReader(node);
  let session,
    busy,
    sequence = 0;
  // This inspector accepts a vector, including empty and simultaneous
  // arrivals. Each socket declares its own input alphabet.
  const selected = node.inputs.includes(example.inlet) ? example.inlet : node.inputs[0];
  const fields = node.inputs.map((port) => {
    const types = node.inputTypes[port];
    const value = port === selected ? (info.requestType ?? example.material ?? types[0]) : '';
    return {
      id: port,
      label: port,
      value,
      options: [{label: '∅', value: ''}, ...types.map((value) => ({value, label: value}))],
    };
  });
  const bar = playback(controls, {
    fields,
    run: (values) => advance(values, 512),
    step: (values) => advance(values, 1),
    reset,
  });
  function display(record, text) {
    frame.replaceChildren(componentFigure(node, record));
    status.textContent = text;
    bar.update({fields: Object.fromEntries(node.inputs.map((port) => [port, {disabled: busy}]))});
  }
  function reset() {
    session = node.session(info.seed?.(example.material));
    const pending = pendingSockets(session.state);
    busy = pending.length > 0;
    display({before: read(session.state), pending}, 'Independent run · initial state');
  }
  function discharge(outputs) {
    return Object.entries(outputs).flatMap(([port, tokens]) => tokens.map((token) => ({port, token})));
  }
  function advance(values, limit) {
    const before = read(session.state);
    const arrivals = [],
      collection = {};
    if (!busy)
      for (const [port, material] of Object.entries(values))
        if (material) {
          const token = {id: 'input-' + ++sequence, material};
          collection[port] = [token];
          arrivals.push({port, token});
        }
    try {
      const {outputs, status, ready, rounds, state} = session.run(collection, {limit});
      const exits = discharge(outputs);
      busy = !ready;
      display(
        {before, arrivals, exits, after: read(state), status, pending: pendingSockets(state)},
        status + ' · ' + rounds + (rounds === 1 ? ' round' : ' rounds'),
      );
    } catch (error) {
      const exits = discharge(error.completed?.outputs ?? {});
      const pending = pendingSockets(session.state);
      busy = pending.length > 0;
      display({before, arrivals, exits, after: read(session.state), pending}, error.message);
    }
  }
  host.append(frame, controls, status);
  reset();
  return host;
}
