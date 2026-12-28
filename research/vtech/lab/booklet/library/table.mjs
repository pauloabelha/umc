// Tables are observations of the interpreter. A row can end on a complete
// lap, a quiet tray, or a quiescent room after the helper has returned.
import {startAt} from '../../../../../src/assembly.js';
const children = (s) => Object.values(s.children ?? {});
function states(s) {
  return [s, ...children(s).flatMap(states)];
}
const marbles = ['B', 'C'];
export function controlOnly(node) {
  return (
    node.kind === 'Shared bit' ||
    isProgram(node) ||
    ['direct-fixed-counter', 'direct-bidirectional', 'direct-decjz'].includes(node.id)
  );
}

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
  return variations(node)[0]?.read ?? readState;
}

export function pendingSockets(state) {
  return states(state).flatMap((c) => Object.entries(c.pending ?? {}));
}

function rockerState(node, s) {
  if (!s.children) return node.kind === 'M-08 Bit' || (s.value == null && !s.held.length);
  return node.children.every((c) => !s.children[c.id] || rockerState(c, s.children[c.id]));
}

function variations(node) {
  const tray = ['Barrel', 'M-18'].includes(node.kind);
  const shared = node.kind === 'Shared bit';
  const paired = ['direct-fixed-counter', 'direct-bidirectional'].includes(node.id);
  const register = paired || node.id === 'direct-decjz';
  const bits = (s) =>
    states(s).filter((c) =>
      register
        ? c.id.endsWith('/D')
        : Number.isInteger(c.value) && (!shared || c.id.split('/').at(-1) === 'D'),
    );
  const result = [];
  const initial = node.initialState();
  if (tray) {
    const find = (s) => (node.kind === 'M-18' ? s : states(s).find((c) => c.id.endsWith('/tray')));
    for (const held of [null, ...marbles]) {
      const s = node.initialState();
      find(s).held = held ? [{material: held, id: 'prior'}] : [];
      result.push({s, read: (q) => find(q).held[0]?.material ?? 'empty', materials: marbles});
    }
  } else if (!register && !shared && (!bits(initial).length || !rockerState(node, initial))) {
    result.push({read: readState, materials: marbles});
  } else {
    const n = register ? 2 : bits(initial).length;
    for (let value = 0; value < 2 ** n; value++) {
      const s = node.initialState();
      bits(s).forEach((b, i) => (b.value = (value >> (paired ? i >> 1 : i)) & 1));
      const read = (q) =>
        bits(q)
          .filter((_, i) => !paired || i === 0 || i === 2)
          .map((b) => b.value)
          .reverse()
          .join('') || '–';
      result.push({s, read, materials: controlOnly(node) ? ['C'] : marbles});
    }
  }
  return result;
}

// The register has a C-only request protocol. Its physical sockets, like
// those of every other component, still admit both materials.
export function isProgram(node) {
  return node.lessonId && node.outputs.includes('halt') && node.outputs.includes('fault');
}

function requests(node, mode, materials) {
  if (mode === 'idle') return [[]];
  if (node.lessonId === 'simple-loop') return marbles.map((m) => [['elevator.in', m]]);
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
  const simple = node.lessonId === 'simple-loop';
  const row = {before: read(s), arrivals, schedule, exits: [], rounds: 0};
  // Keep the existing serialized case format. Status belongs to the last
  // completed round, even when the next contact is rejected.
  Object.defineProperty(row, 'status', {value: null, writable: true});
  const group = {};
  for (const {port, token} of arrivals) (group[port] ??= []).push(token);
  const session = node.session(
    simple && arrivals.length ? startAt(node, arrivals[0].port, arrivals[0].token) : s,
  );
  try {
    while (row.rounds < 512) {
      const r = session.step(row.rounds || simple ? {} : group, {schedule});
      row.rounds++;
      row.status = r.status;
      const state = r.state;
      // Outlet collections are grouped by port, not chronological contacts.
      // Keep earlier emissions even if a subsequent round fails.
      for (const [port, tokens] of Object.entries(r.outputs))
        for (const token of tokens) row.exits.push({port, token});
      row.lap =
        !node.outputs.length &&
        r.paths.some((p) =>
          simple ? p.to === 'elevator.in' : p.to.startsWith('funnel.') && p.to !== 'funnel.drop',
        );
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
  const seeds = isProgram(node) ? [{s: node.initialState(), read: () => 'loaded'}] : variations(node);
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
