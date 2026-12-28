// SI frames. Wires identify the two mouths. Any nonzero transport,
// including a change of height, needs an explicit component.
export function validateFrames(from, to, epsilon = 1e-8) {
  if (from?.direction !== 'output' || to?.direction !== 'input')
    throw Error('Expected an outlet and an inlet');
  for (const k of ['position', 'normal', 'up']) {
    const a = from[k],
      b = to[k];
    if (![a, b].every((v) => v?.length === 3 && v.every(Number.isFinite)))
      throw Error('Missing port frame ' + k);
    const sign = k === 'normal' ? -1 : 1;
    if (a.some((x, i) => Math.abs(x - sign * b[i]) > epsilon)) throw Error('Port mismatch in ' + k);
    if (k !== 'position' && Math.abs(Math.hypot(...a) - 1) > 1e-7) throw Error('Non-unit port axis');
  }
  if (Math.abs(from.up.reduce((v, x, i) => v + x * from.normal[i], 0)) > 1e-7)
    throw Error('Invalid up direction');
  return true;
}
