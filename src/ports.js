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

function types(ports, allowed, alphabet) {
  if (allowed !== undefined && (!allowed || typeof allowed !== 'object' || Array.isArray(allowed) ||
      Object.keys(allowed).some(p => !ports.includes(p))))
    throw TypeError('Expected types for declared ports');
  return Object.freeze(Object.fromEntries(ports.map(port => {
    const values = allowed && Object.hasOwn(allowed, port) ? allowed[port] : materials;
    if (values === materials) return [port, values];
    if (!Array.isArray(values) || !values.length || new Set(values).size !== values.length ||
        Array.from(values).some(v => typeof v !== 'string' || !v || (alphabet && !alphabet.includes(v))))
      throw TypeError('Invalid types at ' + port);
    return [port, Object.isFrozen(values) ? values : Object.freeze([...values])];
  })));
}

export function portContract({inputs, outputs, inputTypes, outputTypes}, alphabet) {
  inputs = names(inputs);
  outputs = names(outputs);
  if (inputs.some(p => outputs.includes(p))) throw Error('Input and output need distinct names');
  return {inputs, outputs, inputTypes: types(inputs, inputTypes, alphabet), outputTypes: types(outputs, outputTypes, alphabet)};
}

export function assertMaterial(types, port, material) {
  if (!types[port].includes(material)) throw Error('Unsupported material ' + material + ' at ' + port);
}

export function fromFrames(ports, {inputTypes, outputTypes} = {}) {
  const side = direction => Object.keys(ports).filter(p => ports[p].direction === direction);
  return portContract({inputs: side('input'), outputs: side('output'), inputTypes, outputTypes}, materials);
}
