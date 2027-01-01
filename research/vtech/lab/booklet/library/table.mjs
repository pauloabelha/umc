// Tables are observations of the interpreter. A row can end on a complete
// lap, a quiet tray, or a quiescent room after the helper has returned.
import {Component} from '../../../../../src/component.js';
const children = (s) => Object.values(s.children ?? {});
function states(s) {
  return [s, ...children(s).flatMap(states)];
}
const marbles = ['B', 'C'];
// Only a rocker declares a binary domain. For an unfamiliar component
// observe its supplied state, including retained values in nested leaves.
function readState(s) {
  const fields = states(s).filter((c) => c.value != null || c.held?.length);
  const values = fields.map(({id, value, held}) => {
    const parts = held.map((t) => t.material);
    if (value != null) parts.unshift(typeof value === 'object' ? JSON.stringify(value) : String(value));
    return (fields.length > 1 ? id + ' = ' : '') + parts.join(' + ');
  });
  return values.join(', ') || '–';
}

export function stateReader(node) {
  if (isProgram(node))
    return (nodeState) => states(nodeState).filter((s) => s.value != null).length + ' stored values';
  return observer(node).read;
}

export function pendingSockets(state) {
  return states(state).flatMap((c) => Object.entries(c.pending ?? {}));
}

// Resolve names within the declaring component. A local ID may be reused
// in another subtree. Never pick the last matching field in a global map.
function fieldReader(node, id) {
  const matches = Component.compile(node).leaves.filter(leaf => leaf.node.id === id);
  if (matches.length !== 1) throw Error('Expected a unique observation field ' + id);
  const path = matches[0].path.slice(1);
  return s => path.reduce((state, key) => state.children[key], s);
}

function digits(node) {
  if (node.probe?.digits) return node.probe.digits.map(group => {
    const fields = group.map(id => fieldReader(node, id));
    return s => fields.map(read => read(s));
  });
  if (node.probe?.binary) return [s => [s]];
  return node.children.flatMap(child =>
    digits(child).map(read => s => read(s.children[child.id])));
}

// A live read never constructs the transition table. A table requests seeds
// explicitly, one state at a time. Only the interpreter computes transitions.
function observer(node) {
  if (node.probe?.store) {
    const find = fieldReader(node, node.probe.store);
    return {
      read: s => find(s).held[0]?.material ?? 'empty',
      *seeds() {
        for (const material of [null, ...marbles]) {
          const s = node.initialState();
          find(s).held = material ? [{material, id: 'prior'}] : [];
          yield s;
        }
      },
    };
  }
  const groups = digits(node);
  if (!groups.length) return {read: readState, *seeds() { yield node.initialState(); }};
  const project = s => groups.map(group => {
    const fields = group(s);
    if (fields.some(field => ![0, 1].includes(field?.value))) throw Error('Missing binary state');
    return fields;
  });
  return {
    read: s => project(s).map(([first]) => first.value).reverse().join(''),
    *seeds() {
      const count = 2 ** groups.length;
      if (!Number.isSafeInteger(count)) throw Error('Too many states to enumerate exactly');
      for (let value = 0; value < count; value++) {
        const s = node.initialState();
        project(s).forEach((bits, i) => {
          for (const bit of bits) bit.value = Math.floor(value / 2 ** i) % 2;
        });
        yield s;
      }
    },
  };
}

function* variations(node) {
  const materials = node.probe?.request ? [node.probe.request] : marbles;
  const {read, seeds} = observer(node);
  for (const s of seeds()) yield {s, read, materials};
}

// Large programs expose a single round from the loaded state.
export function isProgram(node) {
  return node.probe?.rounds === 1;
}

function requests(node, mode, materials) {
  if (mode === 'idle') return [[]];
  if (node.probe?.load) return marbles.map((m) => [[node.probe.load, m]]);
  if (!node.inputs.length) return [[]];
  if (mode !== 'together') return node.inputs.flatMap((port) => materials.map((m) => [[port, m]]));
  // One optional marble per inlet. For a single inlet also exercise
  // the smallest nontrivial collections, using a distinct ID per marble.
  if (node.inputs.length === 1) {
    const [p] = node.inputs;
    return [
      ['B', 'B'],
      ['B', 'C'],
      ['C', 'C'],
    ].map((pair) => pair.map((m) => [p, m]));
  }
  let rows = [[]];
  for (const port of node.inputs)
    rows = rows.flatMap((r) => [r, ...marbles.map((m) => [...r, [port, m]])]);
  return rows.filter((r) => r.length > 1);
}

function observe(node, {s = node.initialState(), read}, arrivals, schedule) {
  const load = node.probe?.load;
  const row = {before: read(s), arrivals, schedule, exits: [], rounds: 0};
  // Keep the existing serialized case format. Status belongs to the last
  // completed round, even when the next contact is rejected.
  Object.defineProperty(row, 'status', {value: null, writable: true});
  const group = {};
  for (const {port, token} of arrivals) (group[port] ??= []).push(token);
  const session = node.session(
    load && arrivals.length ? Component.startAt(node, arrivals[0].port, arrivals[0].token) : s,
  );
  try {
    while (row.rounds < 512) {
      const r = session.step(row.rounds || load ? {} : group, {schedule});
      row.rounds++;
      row.status = r.status;
      const state = r.state;
      // Outlet collections are grouped by port, not chronological contacts.
      // Keep earlier emissions even if a subsequent round fails.
      for (const [port, tokens] of Object.entries(r.outputs))
        for (const token of tokens) row.exits.push({port, token});
      row.lap = !!node.probe?.laps && r.paths.some((p) => node.probe.laps.includes(p.to));
      // Stop a compiled program after its first real round. At this boundary
      // and on a lap, marbles still occupy sockets inside the assembly.
      if (r.ready || row.lap || isProgram(node)) {
        row.after = read(state);
        if (!r.ready) row.pending = pendingSockets(state);
        return row;
      }
    }
    row.error = 'Still running';
  } catch (err) {
    if (/mixed pair/.test(err.message)) row.error = 'Mixed pair required';
    else if (/arrival schedule/.test(err.message)) row.error = 'Order required';
    else throw err;
    Object.defineProperty(row, 'failure', {value: {round: row.rounds + 1, message: err.message}});
  }
  return row;
}

// Keep port names, token identities and the contact schedule separate
// until display. No view writes to a state owned by the running lesson.
export function transitionCases(node, mode = 'single') {
  const rows = [];
  const seeds = isProgram(node)
    ? [{s: node.initialState(), read: () => 'loaded', materials: [node.probe.request]}]
    : variations(node);
  for (const seed of seeds)
    for (const entries of requests(node, mode, mode === 'protocol' ? seed.materials : marbles)) {
      const arrivals = entries.map(([port, material], i) => ({
        port,
        token: {id: 'visitor' + i, material},
      }));
      const row = observe(node, seed, arrivals);
      rows.push(row);
      if (row.error === 'Order required' && arrivals.length === 2) {
        const [a, b] = arrivals.map((v) => v.token.id);
        for (const order of [
          [a, b],
          [b, a],
        ])
          rows.push(observe(node, seed, arrivals, order));
      }
    }
  return rows;
}

// Original five-column projection for serialized booklet receipts.
export function transitionRows(node) {
  if (isProgram(node)) return [];
  const socket = ({port, token}) => port + ' · ' + token.material;
  return transitionCases(node, 'protocol').map((row) => [
    row.before,
    row.arrivals.length ? socket(row.arrivals[0]) : '∅',
    row.error
      ? 'outside protocol'
      : row.lap
        ? '↺ ' + row.arrivals[0].token.material
        : row.exits.map(socket).join(' + ') || (row.arrivals.length ? 'held' : '∅'),
    row.after ?? '–',
    row.error ? '–' : row.rounds,
  ]);
}

// An M row requires an explicit declaration and two matching observations.
// Keep the raw record for selection, including its original marble identity.
export function compactCases({probe}, cases) {
  const rows = cases.filter(r => !r.error && r.arrivals.length === 1);
  const groups = new Map();
  const key = r => JSON.stringify([
    r.arrivals[0].port, r.before, r.after, r.status, r.lap, r.exits.map(e => e.port),
    r.pending?.map(([p, ts]) => [p, ts.map(t => t.id === r.arrivals[0].token.id ? 'M' : t.material)]),
  ]);
  if (probe?.materialIndependent) {
    for (const row of rows) {
      const id = key(row);
      if (!groups.has(id)) groups.set(id, []);
      groups.get(id).push(row);
    }
  }
  return rows.flatMap(r => {
    const group = groups.size ? groups.get(key(r)) : null;
    const mono = group?.length === 2 &&
      new Set(group.map(i => i.arrivals[0].token.material)).size === 2 &&
      group.every(i => i.lap || (i.exits.length === 1 && i.exits[0].token.id === i.arrivals[0].token.id));
    if (mono && group[0] !== r) return [];
    const {port, token} = r.arrivals[0];
    const type = t => mono && t.id === token.id ? 'M' : t.material;
    const emitted = r.lap ? 'return (obs.): ' + type(token)
      : r.exits.map(e => e.port + ': ' + type(e.token)).join('; ') || '—';
    const pending = (r.pending ?? []).map(([p, ts]) => p + ': ' + ts.map(type).join(', '));
    const after = [r.after, ...pending].filter(v => v && v !== '–').join(' · ') || '—';
    return [{record: r, cells: [port + ': ' + type(token), r.before, after, emitted]}];
  });
}
