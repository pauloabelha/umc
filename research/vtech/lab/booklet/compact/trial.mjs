import {createLoop} from '../loop/index.mjs';
import {makeCompact} from './assembly.mjs';

export async function trial(options = {}) {
  const {
    laps = 4,
    hz = 960,
    mass = options.material === 'C' ? 0.004 : 0.002,
    material = mass === 0.004 ? 'C' : 'B',
  } = options;
  if (!['B', 'C'].includes(material) || !Number.isFinite(mass) || mass <= 0)
    throw Error('Invalid sphere');
  if (!Number.isSafeInteger(hz) || hz < 1) throw Error('Invalid frequency');
  if (!Number.isSafeInteger(laps) || laps < 1) throw Error('Invalid lap count');
  const s = await createLoop({
    ...options,
    mass,
    material,
    make: makeCompact,
    mode: 'physics',
  });
  try {
    let result = s.snapshot();
    while (result.laps < laps && result.status === 'running') result = s.step(16);
    const {
      status,
      reason,
      bit,
      laps: completed,
      current: {position, time, component},
    } = result;
    return {options, status, reason, bit, completed, position, time, component, events: s.events};
  } finally {
    s.dispose();
  }
}

if (process.argv[1]?.endsWith('/compact/trial.mjs'))
  for (const opt of process.argv.slice(2)) console.log(JSON.stringify(await trial(JSON.parse(opt))));
