// Tables are observations of the interpreter. A row can end on a complete
// lap, a quiet tray, or a quiescent room after the helper has returned.
import {TransitionError, ScheduleRequired} from './transition-error.js';
import {materials as marbles} from './ports.js';
import {compile} from './topology.js';
import {launchTarget, startAt} from './assembly.js';
const children = (s) => Object.values(s.children ?? {});
function states(s) {
  return [s, ...children(s).flatMap(states)];
}
// Synthetic arrivals must not impersonate a resident or an in-flight token.
function occupiedIds(state) {
  const ids = new Set();
  for (const s of states(state)) {
    for (const t of s.held ?? []) ids.add(t.id);
    for (const bag of Object.values(s.pending ?? {})) for (const t of bag) ids.add(t.id);
  }
  return ids;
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
  return observer(node).read;
}

export function pendingSockets(state) {
  return states(state).flatMap((c) => Object.entries(c.pending ?? {}));
}

// Resolve names within the declaring component. A local ID may be reused
// in another subtree. Never pick the last matching field in a global map.
function fieldReader(node, id) {
  const matches = compile(node).leaves.filter(leaf => leaf.node.id === id);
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

// Private, mixed-radix counter. The rightmost entry varies fastest.
// Consumers see one combination at a time and never retain the cursor.
function* combinations(radices) {
  const cursor = new Uint8Array(radices.length);
  for (;;) {
    yield cursor;
    let i = cursor.length - 1;
    while (i >= 0 && ++cursor[i] === radices[i]) cursor[i--] = 0;
    if (i < 0) return;
  }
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
          const field = find(s);
          field.held = [];
          if (material) {
            const used = occupiedIds(s);
            let id = 'prior', i = 0;
            while (used.has(id)) id = 'prior' + i++;
            field.held.push({material, id});
          }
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
    *seeds(collect) {
      if (collect && !Number.isSafeInteger(2 ** groups.length))
        throw Error('Too many states to enumerate exactly');
      for (const value of combinations(groups.map(() => 2))) {
        const s = node.initialState();
        project(s).forEach((bits, i) => {
          for (const bit of bits) bit.value = value[groups.length - 1 - i];
        });
        yield s;
      }
    },
  };
}

function* variations(node, collect) {
  const materials = node.probe?.request ? [node.probe.request] : marbles;
  const {read, seeds} = observer(node);
  for (const s of seeds(collect)) yield {s, read, materials};
}

// Large programs expose a single round from the loaded state.
export function isProgram(node) {
  return node.probe?.rounds === 1;
}

function* requests(node, mode, materials) {
  if (mode === 'idle') {
    yield [];
    return;
  }
  if (node.probe?.load) {
    const {child, input} = launchTarget(node, node.probe.load);
    for (const m of materials)
      if (child.inputTypes[input].includes(m)) yield [[node.probe.load, m]];
    return;
  }
  if (!node.inputs.length) {
    yield [];
    return;
  }
  const allowed = port => materials.filter(m => node.inputTypes[port].includes(m));
  if (mode !== 'together') {
    for (const port of node.inputs)
      for (const m of allowed(port)) yield [[port, m]];
    return;
  }
  // A single inlet can still receive a pair of distinct visitors.
  if (node.inputs.length === 1) {
    const [port] = node.inputs, types = allowed(port);
    for (let i = 0; i < types.length; i++)
      for (let j = i; j < types.length; j++) yield [[port, types[i]], [port, types[j]]];
    return;
  }
  // Zero leaves an inlet empty. Each positive index selects one legal material.
  const choices = node.inputs.map(allowed);
  for (const indices of combinations(choices.map(types => 1 + types.length))) {
    const entries = [];
    indices.forEach((index, i) => {
      if (index) entries.push([node.inputs[i], choices[i][index - 1]]);
    });
    if (entries.length > 1) yield entries;
  }
}

function observe(node, {s = node.initialState(), read}, arrivals, schedule) {
  const load = node.probe?.load;
  const row = {before: read(s), arrivals, schedule, exits: [], rounds: 0};
  // Keep the existing serialized case format. Status belongs to the last
  // completed round, even when the next contact is rejected.
  Object.defineProperty(row, 'status', {value: null, writable: true});
  const group = {};
  for (const {port, token} of arrivals) (group[port] ??= []).push(token);
  const session = node.semantic(
    load && arrivals.length ? startAt(node, arrivals[0].port, arrivals[0].token) : s,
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
    if (!(err instanceof TransitionError)) throw err;
    row.error = err.label;
    const failure = {round: row.rounds + 1, message: err.message};
    if (err instanceof ScheduleRequired) failure.needsSchedule = true;
    Object.defineProperty(row, 'failure', {value: failure});
  }
  return row;
}

function visitors(entries, used) {
  let next = 0;
  return entries.map(([port, material]) => {
    let id;
    do id = 'visitor' + next++; while (used.has(id));
    return {port, token: {id, material}};
  });
}

function* records(node, mode, collect) {
  const seeds = isProgram(node)
    ? [{s: node.initialState(), read: () => 'loaded', materials: node.probe.request ? [node.probe.request] : marbles}]
    : variations(node, collect);
  for (const seed of seeds) {
    const used = occupiedIds(seed.s);
    for (const entries of requests(node, mode, mode === 'protocol' ? seed.materials : marbles)) {
      const arrivals = visitors(entries, used);
      const row = observe(node, seed, arrivals);
      if (row.failure?.needsSchedule && arrivals.length === 2) {
        // Save the IDs before yielding. A reader can edit the returned row
        // without changing the next two experiments.
        const [a, b] = arrivals.map(v => v.token.id);
        yield row;
        yield observe(node, seed, visitors(entries, used), [a, b]);
        yield observe(node, seed, visitors(entries, used), [b, a]);
      } else yield row;
    }
  }
}

export function* transitionRows(node, mode = 'single') {
  yield* records(node, mode, false);
}

export function transitionCases(node, mode = 'single') {
  return Array.from(records(node, mode, true));
}
