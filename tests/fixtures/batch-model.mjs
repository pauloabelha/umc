import {setTimeout as delay} from 'node:timers/promises';
import {additive, serial} from '../../src/mechanics/transport.js';

export async function prepare({gains, count, invalid} = {}) {
  if (invalid) return null;
  if (count) Atomics.add(count, 0, 1);
  const path = serial(gains.map(gain => additive({gain})));
  return ({head, wait, crash}) => {
    if (crash) process.exit(7);
    if (!Number.isFinite(head)) throw Error('Missing head');
    const out = path.apply(head);
    return wait ? delay(wait, out) : out;
  };
}
