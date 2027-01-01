// Common to placed parts, ideal leaves, composites and their public controls.
export const materials = Object.freeze(['B', 'C']);

export function socketName(s) {
  if (typeof s !== 'string' || !s || s.includes('.') || Object.hasOwn(Object.prototype, s))
    throw Error('Invalid socket name ' + s);
  return s;
}

function names(list) {
  if (!Array.isArray(list)) throw TypeError('Expected a list of ports');
  const result = Array.from(list, socketName);
  if (new Set(result).size !== result.length) throw Error('Repeated port');
  return Object.freeze(result);
}

function types(ports, allowed) {
  return Object.freeze(Object.fromEntries(ports.map(port => {
    const values = allowed?.[port] ?? materials;
    if (values === materials) return [port, values];
    if (!Array.isArray(values) || !values.length || new Set(values).size !== values.length ||
        Array.from(values).some(v => typeof v !== 'string' || !v))
      throw TypeError('Invalid types at ' + port);
    return [port, Object.isFrozen(values) ? values : Object.freeze([...values])];
  })));
}

export function portContract({inputs, outputs, inputTypes, outputTypes}) {
  inputs = names(inputs);
  outputs = names(outputs);
  if (inputs.some(p => outputs.includes(p))) throw Error('Input and output need distinct names');
  return {inputs, outputs, inputTypes: types(inputs, inputTypes), outputTypes: types(outputs, outputTypes)};
}

export function fromFrames(ports) {
  const side = direction => Object.keys(ports).filter(p => ports[p].direction === direction);
  return portContract({inputs: side('input'), outputs: side('output')});
}
