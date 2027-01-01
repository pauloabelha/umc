// A boundary view, not an animation. Port stems stop at the component.
// An internal return or a pending marble is never drawn as an external exit.
import {describe} from './reflection.js';

function part(parent, cls, text = '') {
  const item = document.createElement('span');
  item.className = 'cf-' + cls;
  item.textContent = text;
  parent.append(item);
  return item;
}

function marble(parent, {material, id}) {
  const bead = part(parent, 'marble', material);
  bead.dataset.material = material;
  if (id !== undefined) bead.dataset.token = id;
}

function ports(host, side, names, events = []) {
  const column = part(host, side);
  for (const name of names) {
    const port = part(column, 'port');
    port.dataset.port = name;
    part(port, 'name', name);
    const seen = events.filter((event) => event.port === name);
    if (name.length > 10 || (seen.length && (name.length > 5 || seen.length > 1))) {
      port.dataset.stack = 'true';
    }
    if (seen.length) {
      const beads = part(port, 'beads');
      for (const {token} of seen) marble(beads, token);
      port.dataset.active = 'true';
    }
  }
}

function state(core, record, types) {
  const {before, after, error, lap, pending = []} = record;
  if (before !== '–') {
    const values = part(core, 'state');
    const value = (v) => {
      if (types.includes(v)) marble(values, {material: v});
      else part(values, v.length > 3 ? 'word' : 'value', v);
    };
    value(before);
    if (after !== undefined && (before !== after || record.exits?.length)) {
      part(values, 'arrow', '→');
      value(after);
    }
  }
  if (error) part(core, 'note', error);
  if (record.status === 'waiting' && !error) part(core, 'note', 'Waiting');
  if (lap) part(core, 'note', '↺  One lap');
  for (const [socket, tokens] of pending) {
    const held = part(core, 'pending');
    for (const token of tokens) marble(held, token);
    part(held, 'name', socket);
  }
}

export function componentFigure(component, record) {
  const node = describe(component);
  if (typeof document === 'undefined') return {
    id: node.id, kind: node.kind, inputs: node.inputs, outputs: node.outputs, record,
  };
  const figure = document.createElement('figure');
  figure.className = 'component-figure';
  figure.setAttribute('aria-label', (node.kind ?? node.id) + ' · inlets, state and outlets');
  const layout = part(figure, 'layout');
  ports(layout, 'in', node.inputs, record?.arrivals);
  const core = part(layout, 'core');
  part(core, 'kind', node.kind ?? node.id);
  if (record) state(core, record, Object.values(node.inputTypes).flat());
  if (!node.outputs.length && !record?.lap) {
    part(core, 'note', node.inputs.length ? 'No outlets' : 'No external ports');
  }
  ports(layout, 'out', node.outputs, record?.exits);
  return figure;
}
