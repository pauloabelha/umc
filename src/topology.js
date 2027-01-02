import {interpret} from './wiring.js';

// Compile a boundary alias once. Slots identify occurrences, including reused
// definitions and siblings whose descendants happen to share a local name.
const compiled = new WeakMap();
export function compile(root, {atomic} = {}) {
  if (!atomic && compiled.has(root)) return compiled.get(root);
  const leaves = [], links = [];
  const boundary = interpret(root, {
    atomic,
    leaf(node, path) {
      const component = leaves.length;
      const def = node.component ?? node;
      leaves.push(Object.freeze({node, path: Object.freeze(path)}));
      return new Map([...def.inputs, ...def.outputs].map(port =>
        [port, Object.freeze({component, port})]));
    },
    assembly(node, children, wires, path) {
      const sockets = new Map();
      const parts = new Map(node.children.map((c,i) => [c.id, children[i]]));
      Object.freeze(path);
      for (const wire of wires) {
        const [a,p] = wire.from.split('.'), [b,q] = wire.to.split('.');
        const from = parts.get(a)?.get(p), to = parts.get(b)?.get(q);
        if ((a !== node.id && !from) || (b !== node.id && !to))
          throw Error('Unresolved connection ' + wire.from + ' → ' + wire.to);
        if (a === node.id) sockets.set(p, to);
        else if (b === node.id) sockets.set(q, from);
        else links.push(Object.freeze({from, to, wire, path}));
      }
      return sockets;
    },
  });
  const expose = names => Object.freeze(Object.fromEntries(names.map(p => [p, boundary.get(p)])));
  const def = root.component ?? root;
  const plan = Object.freeze({
    leaves: Object.freeze(leaves), links: Object.freeze(links),
    inputs: expose(def.inputs), outputs: expose(def.outputs),
  });
  if (!atomic && Object.isFrozen(root)) compiled.set(root, plan);
  return plan;
}

// Every boundary alias has a structured occurrence address. Include the
// outermost socket (also the sole address of a leaf), then its child aliases.
// Names may contain slashes, so the path is an array, not a joined string.
export function boundaryAliases(root, side = 'outputs') {
  if (side !== 'inputs' && side !== 'outputs') throw Error('Unknown boundary side ' + side);
  const def = root.definition();
  return Object.freeze(def[side].flatMap(external => {
    const path = root.portPath(external);
    return path.map(({node, port}, i) => Object.freeze({
      external, node, port, path: Object.freeze(path.slice(0, i + 1).map(p => p.node.id)),
    }));
  }));
}
