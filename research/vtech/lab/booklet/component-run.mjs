import {playback} from './controls.mjs';
import {componentFigure} from './component-figure.mjs';
import {pendingSockets, stateReader} from './library/table.mjs';

// A contact may hold the visitor, pass it on or release several marbles.
// Keep their original IDs, even when two visitors have the same material.
function contactTrail() {
  const panel = document.createElement('details');
  const summary = document.createElement('summary');
  const list = document.createElement('ol');
  list.className = 'contact-trail';
  panel.append(summary, list);
  const limit = 128;
  function tokenLabel({material, id}) {
    const label = document.createElement('span');
    const bead = document.createElement('b');
    bead.className = 'cf-marble';
    bead.dataset.material = bead.textContent = material;
    label.append(bead, ' ' + id);
    return label;
  }
  return {
    panel,
    show(events, total) {
      panel.hidden = !total;
      list.replaceChildren();
      if (!total) return;
      const count = document.createElement('span');
      count.textContent = total > limit ? 'First ' + limit + ' of ' + total : total;
      summary.replaceChildren('Leaf contacts', count);
      for (const {round, event} of events) {
        const {id, input, token, output, emitted} = event;
        const row = document.createElement('li');
        const when = document.createElement('span');
        when.textContent = 'R' + round;
        when.setAttribute('aria-label', 'Round ' + round);
        const part = document.createElement('strong');
        part.textContent = id;
        const path = document.createElement('div');
        path.append(input, tokenLabel(token), '→', output ?? 'held');
        for (const t of emitted) path.append(tokenLabel(t));
        row.append(when, part, path);
        list.append(row);
      }
      list.scrollTop = 0;
    },
    limit,
  };
}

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
  const trail = node.children.length ? contactTrail() : null;
  let session,
    busy,
    clock,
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
    clock = 0;
    if (trail) {
      trail.panel.open = false;
      trail.show([], 0);
    }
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
    // Observe each round before aggregation so simultaneous contacts have
    // the same round number. A Step continues the retained session clock.
    const contacts = [],
      exits = [];
    let total = 0,
      rounds = 0,
      result;
    try {
      do {
        result = session.step(rounds ? {} : collection);
        rounds++;
        clock++;
        exits.push(...discharge(result.outputs));
        if (trail)
          for (const event of result.events) {
            if (total++ < trail.limit) contacts.push({round: clock, event});
          }
      } while (!result.ready && rounds < limit);
      const {status, ready, state} = result;
      busy = !ready;
      display(
        {before, arrivals, exits, after: read(state), status, pending: pendingSockets(state)},
        status + ' · ' + rounds + (rounds === 1 ? ' round' : ' rounds'),
      );
    } catch (error) {
      const pending = pendingSockets(session.state);
      busy = pending.length > 0;
      display({before, arrivals, exits, after: read(session.state), pending}, error.message);
    }
    trail?.show(contacts, total);
  }
  host.append(frame, controls, status);
  if (trail) host.append(trail.panel);
  reset();
  return host;
}
