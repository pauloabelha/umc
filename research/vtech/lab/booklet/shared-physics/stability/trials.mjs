import {railTrials} from './taper.mjs';
import {boundaryTrials} from './screen.mjs';
const stages = [
  'wall',
  'neck',
  'both',
  'high',
  'taper',
  'offset',
  'extend',
  'validate',
  'upstream',
  'cheeks',
  'compact',
  'combined',
  'balance',
];
const [which = 'all', shard] = process.argv.slice(2);
if (which !== 'all' && !stages.includes(which)) throw Error('Unknown trial');
if (shard !== undefined && !['0', '1'].includes(shard)) throw Error('Invalid shard');
for (const stage of stages)
  if (which === 'all' || stage === which) {
    const run = ['taper', 'offset', 'extend', 'validate'].includes(stage) ? railTrials : boundaryTrials;
    await run(stage, shard === undefined ? undefined : Number(shard));
  }
