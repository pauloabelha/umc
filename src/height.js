import {interpret} from './wiring.js';
// Relative port heights, in a single unit chosen by the caller. Each
// component may translate vertically but its socket offsets stay fixed.
// Unknown heights are obligations, never a free zero-height connection.
export function heights(nodes, wires) {
  const byId = new Map(nodes.map((c) => [c.id, c]));
  const graph = new Map(nodes.map((n) => [n.id, []])),
    open = [];
  if (byId.size !== nodes.length) throw Error('Repeated instance');
  const read = (key, side) => {
    const [owner, port] = key.split('.');
    const node = byId.get(owner);
    if (!node?.[side].includes(port)) throw Error('Invalid socket ' + key);
    return [owner, node.heights?.[port]];
  };
  for (const link of wires) {
    const [a, x] = read(link.from, 'outputs'),
      [b, y] = read(link.to, 'inputs');
    if (!Number.isFinite(x) || !Number.isFinite(y)) {
      open.push(link);
      continue;
    }
    graph.get(a).push([b, x - y, link]);
    graph.get(b).push([a, y - x, link]);
  }
  const elevation = new Map(),
    conflicts = [];
  const seen = new Set();
  for (const node of nodes) {
    if (elevation.has(node.id)) continue;
    elevation.set(node.id, 0);
    const todo = [node.id];
    while (todo.length) {
      const a = todo.pop();
      for (const [b, delta, link] of graph.get(a)) {
        if (seen.has(link)) continue;
        seen.add(link);
        const required = elevation.get(a) + delta;
        if (!elevation.has(b)) {
          elevation.set(b, required);
          todo.push(b);
        } else if (Math.abs(required - elevation.get(b)) > 1e-8)
          conflicts.push({...link, residual: required - elevation.get(b)});
      }
    }
  }
  return {
    elevation,
    open,
    conflicts,
    status: conflicts.length ? 'inconsistent' : open.length ? 'open' : 'balanced',
  };
}

// Eliminate boundary aliases first. Solving child assemblies separately
// would silently identify unrelated vertical origins in a parallel group.
export function checkLevels(root, kit) {
  const leaves = [],
    wires = [];
  interpret(root, {
    leaf(n, path) {
      const id = path.map(encodeURIComponent).join('/');
      leaves.push({id, inputs: n.inputs, outputs: n.outputs, heights: kit.profile(n)?.heights ?? {}});
      const ports = Object.fromEntries([...n.inputs, ...n.outputs].map((p) => [p, id + '.' + p]));
      return {id: n.id, ports};
    },
    assembly(n, children, links) {
      const sockets = new Map(children.map((c) => [c.id, c.ports]));
      const ports = {};
      for (const link of links) {
        const [a, p] = link.from.split('.'),
          [b, q] = link.to.split('.');
        const output = sockets.get(a)?.[p],
          input = sockets.get(b)?.[q];
        if (a === n.id) ports[p] = input;
        else if (b === n.id) ports[q] = output;
        else wires.push({id: link.id, from: output, to: input});
      }
      return {id: n.id, ports};
    },
  });
  return heights(leaves, wires);
}
