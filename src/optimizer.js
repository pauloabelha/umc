// Untimed observation at public sockets and named checkpoints. This is
// deliberately independent of any kit, simulator, or coordinate system.
import {leaf, compose, unplace} from './assembly.js';

const owner = (s) => s.split('.')[0];
function group(items, key) {
  const groups = new Map();
  for (const item of items) {
    const k = key(item);
    if (!groups.has(k)) groups.set(k, []);
    groups.get(k).push(item);
  }
  return groups;
}

// A declared law is required. Probe every inlet and material as a guard
// against a mistaken declaration. Arity alone never grants transparency.
function checkPass(node) {
  const initial = node.initialState();
  if (!node.inputs.length || node.outputs.length !== 1 || initial.value !== null || initial.held.length)
    throw Error('Not a stateless transport: ' + node.id);
  for (const input of node.inputs)
    for (const material of node.inputTypes[input]) {
      const token = Object.freeze({id: 'probe', material});
      const {outputs, state} = node.step({[input]: [token]});
      const bag = outputs[node.outputs[0]];
      if (bag.length !== 1 || bag[0] !== token || state.value !== null || state.held.length)
        throw Error('Not an identity transport: ' + node.id);
    }
}

// Alias composite boundary sockets before following the wires. A retained
// room is opaque, including its private inventory and local schedule.
export function routesOf(
  root,
  {serialized, transparent = () => false, opaque = () => false, structure = () => false},
) {
  if (serialized !== true) throw Error('Requires serialized admission');
  if (!root.children.length || opaque(root)) throw Error('Expected an open composite');
  const kept = new Map(),
    pass = new Map(),
    links = new Map(),
    used = new Set([root.id]);
  const initial = root.initialState();
  if (initial.active?.length || Object.keys(initial.pending ?? {}).length)
    throw Error('Assembly in flight');
  function flatten(node, path) {
    if (node !== root && (opaque(node) || !node.children.length)) {
      const id = used.has(node.id) ? path.map(encodeURIComponent).join('/') : node.id;
      if (used.has(id)) throw Error('Ambiguous checkpoint ' + id);
      used.add(id);
      if (!opaque(node) && transparent(node)) {
        checkPass(node);
        pass.set(id, node);
      } else if (structure(node)) {
        const s = node.initialState();
        if (node.inputs.length || node.outputs.length || s.value !== null || s.held.length)
          throw Error('Cannot erase active structure ' + id);
      } else kept.set(id, node);
      return Object.fromEntries([...node.inputs, ...node.outputs].map((p) => [p, id + '.' + p]));
    }
    const ports = {};
    const children = new Map(node.children.map((c) => [c.id, flatten(c, [...path, c.id])]));
    for (const {from, to} of node.wires) {
      const [a, p] = from.split('.'),
        [b, q] = to.split('.');
      if (a === node.id) ports[p] = children.get(b)[q];
      else if (b === node.id) ports[q] = children.get(a)[p];
      else links.set(children.get(a)[p], children.get(b)[q]);
    }
    return ports;
  }
  const boundary = flatten(root, []);
  const sources = root.inputs.map((p) => root.id + '.' + p);
  root.inputs.forEach((p) => links.set(root.id + '.' + p, boundary[p]));
  root.outputs.forEach((p) => links.set(boundary[p], root.id + '.' + p));
  for (const [id, n] of kept) for (const port of n.outputs) sources.push(id + '.' + port);
  const visited = new Set();
  const routes = sources.sort().map((from) => {
    let to = links.get(from);
    const path = [],
      seen = new Set();
    while (to && pass.has(owner(to))) {
      const id = owner(to);
      if (seen.has(id)) throw Error('Unobserved circulation at ' + id);
      seen.add(id);
      visited.add(id);
      path.push(id);
      to = links.get(id + '.' + pass.get(id).outputs[0]);
    }
    if (!to) throw Error('Missing destination for ' + from);
    return {from, to, path};
  });
  if (visited.size !== pass.size) throw Error('Unobserved transport: pin a checkpoint');
  const signature = JSON.stringify([
    root.id,
    root.inputs,
    root.outputs,
    [...kept].map(([id, n]) => [id, n.kind, n.inputs, n.outputs]).sort(),
    routes.map(({from, to}) => [from, to]),
  ]);
  return {routes, kept, pass, signature};
}

function descent(loss, choices) {
  const best = [{count: 0}];
  for (let i = 1; i <= loss; i++)
    for (const part of choices) {
      const head = best[i - part.fall];
      if (head && (!best[i] || head.count + 1 < best[i].count)) best[i] = {count: head.count + 1, part};
    }
  if (!best[loss]) throw Error('No exact descending path for ' + loss);
  const path = [];
  for (let i = loss; i > 0; i -= best[i].part.fall) path.push(best[i].part);
  return path.reverse();
}

// For each distinct destination work up from the deepest source. At most
// one powered stage per tier is needed if level joins are available. A
// single path needing d>0 forces at least ceil(d/rise) such stages.
// This minimizes powered leaves in this acyclic, unrestricted routing
// model. It says nothing about footprint, time or available mechanical work.
export function optimize(root, policy) {
  const original = routesOf(root, policy);
  const {routes, kept, signature, pass} = original;
  const {riseNeeded, lift, drops} = policy;
  const children = Array.from(kept, ([id, node]) => unplace(node, id)),
    wires = [],
    added = new Set();
  if (
    riseNeeded &&
    (!Number.isSafeInteger(lift.rise) ||
      lift.rise <= 0 ||
      drops.some((p) => !Number.isSafeInteger(p.fall) || p.fall <= 0))
  )
    throw Error('Invalid height catalogue');
  const link = (from, to) => wires.push({from, to});
  let serial = 0;
  function insert(sources, part, delta = 0) {
    let id;
    do {
      id = '@' + serial++;
    } while (kept.has(id) || root.id === id);
    const inputs = sources.length === 1 ? ['in'] : ['left', 'right'];
    const node = leaf({
      id,
      kind: part,
      delta,
      inputs,
      outputs: ['out'],
      commutes: true,
      receive: ({token}) => ({output: 'out', emitted: [token], value: null, held: []}),
    });
    added.add(node);
    children.push(node);
    sources.forEach((from, i) => link(from, id + '.' + inputs[i]));
    return id + '.out';
  }
  function merge(ends) {
    return ends.reduce((left, right) => insert([left, right], 'Join'));
  }
  function lower(end, loss) {
    return descent(loss, drops).reduce((s, p) => insert([s], p.id, -p.fall), end);
  }
  let stages = 0;
  for (const [target, paths] of group(routes, (r) => r.to)) {
    let end;
    if (!riseNeeded) end = merge(paths.map((p) => p.from));
    else {
      const debts = paths.map((r) => ({from: r.from, d: riseNeeded(r)}));
      if (debts.some((p) => !Number.isSafeInteger(p.d))) throw Error('Expected an integer rise');
      const tiers = group(debts, (p) => Math.max(0, Math.ceil(p.d / lift.rise)));
      let next = null;
      for (let k = Math.max(...tiers.keys()); k >= 0; k--) {
        const starts = group(tiers.get(k) ?? [], (p) => p.d);
        if (next !== null) {
          if (!starts.has(next)) starts.set(next, []);
          starts.get(next).push({from: end});
        }
        const depth = Math.max(0, ...starts.keys());
        end = merge(
          Array.from(starts, ([d, points]) => lower(merge(points.map((p) => p.from)), depth - d)),
        );
        if (k) {
          end = insert([end], lift.id, lift.rise);
          next = depth - lift.rise;
          stages++;
        }
      }
    }
    if (owner(end) === root.id && owner(target) === root.id) end = insert([end], 'Pass');
    link(end, target);
  }
  const node = compose({
    id: root.id,
    kind: root.kind,
    inputs: root.inputs,
    outputs: root.outputs,
    children,
    wires,
    seedChildren: [],
  });
  const after = routesOf(node, {...policy, transparent: (n) => added.has(n)});
  if (signature !== after.signature) throw Error('Checkpoint wiring changed');
  if (riseNeeded)
    for (const r of after.routes) {
      const delta = r.path.reduce((sum, id) => sum + after.pass.get(id).delta, 0);
      if (delta !== riseNeeded(r)) throw Error('Height changed at ' + r.from);
    }
  return {
    node,
    routes,
    signature,
    original,
    after,
    removed: pass.size,
    added: added.size,
    stages: riseNeeded ? stages : null,
  };
}
