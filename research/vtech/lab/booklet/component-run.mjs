import {componentFigure} from './component-figure.mjs';
import {pendingSockets, stateReader} from './library/table.mjs';

// Local experiment for any selected node. Concrete mechanisms and the
// parent lesson never participate. Inputs are admitted once per request.
export function componentRun(node, info, example) {
  const host = document.createElement('div');
  host.className = 'component-run';
  const frame = document.createElement('div');
  const inputs = document.createElement('div');
  const controls = document.createElement('div');
  inputs.className = controls.className = 'bar';
  const status = document.createElement('output');
  status.setAttribute('aria-live', 'polite');
  const read = stateReader(node);
  let session,
    busy,
    sequence = 0;
  const fields = node.inputs.map((port, i) => {
    const label = document.createElement('label');
    const select = document.createElement('select');
    const initial =
      example.inlet && node.inputs.includes(example.inlet) ? port === example.inlet : i === 0;
    const material = initial ? (info.control ? 'C' : 'B') : '';
    select.append(new Option('∅', ''));
    for (const type of node.inputTypes[port])
      select.append(new Option(type, type, false, type === material));
    label.append(port + ' ', select);
    inputs.append(label);
    return {port, select};
  });
  function button(name, key, click) {
    const b = document.createElement('button');
    b.textContent = name;
    b.dataset.action = key;
    b.onclick = click;
    controls.append(b);
  }
  function display(record, text) {
    frame.replaceChildren(componentFigure(node, record));
    status.textContent = text;
    for (const {select} of fields) select.disabled = busy;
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
  function advance(limit) {
    const before = read(session.state);
    const arrivals = [],
      collection = {};
    if (!busy)
      for (const {port, select} of fields)
        if (select.value) {
          const token = {id: 'input-' + ++sequence, material: select.value};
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
  button('Run', 'run', () => advance(512));
  button('Step', 'step', () => advance(1));
  button('Reset', 'reset', reset);
  host.append(inputs, frame, controls, status);
  reset();
  return host;
}
