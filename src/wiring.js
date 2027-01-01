// Algebra over named component contracts. No renderer, solver, or kit.
// A wire is a port identification. An exposed mouth keeps its actual frame.
import {compose} from './assembly.js';

const definition = child => child.definition?.() ?? child;
export function wire(id, children, links = [], options = {}) {
  children = children.map(definition);
  const consumed = new Set(links.map((w) => w.from));
  const fed = new Set(links.map((w) => w.to));
  const inputs = [],
    outputs = [],
    frames = {},
    wires = [...links];
  for (const child of children) {
    for (const direction of ['inputs', 'outputs'])
      for (const port of child[direction]) {
        const input = direction === 'inputs',
          socket = child.id + '.' + port;
        if ((input ? fed : consumed).has(socket)) continue;
        const exposed = child.id + '/' + port;
        (input ? inputs : outputs).push(exposed);
        if (child.frames?.[port]) frames[exposed] = child.frames[port];
        const boundary = id + '.' + exposed;
        wires.push(input ? {from: boundary, to: socket} : {from: socket, to: boundary});
      }
  }
  return compose({kind: id, ...options, id, children, inputs, outputs, frames, wires});
}
export const parallel = (id, ...children) => wire(id, children);
export function series(id, left, right, order) {
  left = definition(left);
  right = definition(right);
  order ??= right.inputs;
  if (
    left.outputs.length !== right.inputs.length ||
    order.length !== right.inputs.length ||
    new Set(order).size !== order.length ||
    order.some((p) => !right.inputs.includes(p))
  )
    throw Error('Series requires a bijection of the two interfaces');
  return wire(
    id,
    [left, right],
    left.outputs.map((port, i) => ({from: left.id + '.' + port, to: right.id + '.' + order[i]})),
  );
}
export function feedback(id, node, pairs) {
  node = definition(node);
  return wire(
    id,
    [node],
    pairs.map(([out, input]) => ({from: node.id + '.' + out, to: node.id + '.' + input})),
  );
}

// Interpret the very same tree. Never infer a physical model from a logical
// transition. A kit may reject an interface or return a partial obligation.
export function interpret(node, backend, path = [node.id ?? node.name]) {
  if (backend.atomic?.(node, path) || !node.children?.length) return backend.leaf(node, path);
  return backend.assembly(
    node,
    node.children.map((child) => interpret(child, backend, [...path, child.id])),
    node.wires,
    path,
  );
}
