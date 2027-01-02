// A known frame belongs to one declared socket; a point alone is not a frame.
export function assertFrame(frame, direction) {
  if (!['input','output'].includes(direction) || frame?.direction!==direction)throw Error('Invalid port direction');
  for(const k of ['position','normal','up'])
    if(!Array.isArray(frame[k])||frame[k].length!==3||!frame[k].every(Number.isFinite))throw Error('Missing port frame '+k);
  for(const k of ['normal','up'])
    if(Math.abs(Math.hypot(...frame[k])-1)>1e-7)throw Error('Non-unit port axis');
  if(Math.abs(frame.normal.reduce((sum,v,i)=>sum+v*frame.up[i],0))>1e-7)throw Error('Invalid up direction');
  return frame;
}

// SI frames. Wires identify the two mouths. Any nonzero transport,
// including a change of height, needs an explicit component.
export function validateFrames(from, to, epsilon = 1e-8) {
  if (from?.direction !== 'output' || to?.direction !== 'input')
    throw Error('Expected an outlet and an inlet');
  assertFrame(from,'output');
  assertFrame(to,'input');
  for (const k of ['position', 'normal', 'up']) {
    const a = from[k], b = to[k];
    const sign = k === 'normal' ? -1 : 1;
    if (a.some((x, i) => Math.abs(x - sign * b[i]) > epsilon)) throw Error('Port mismatch in ' + k);
  }
  return true;
}
