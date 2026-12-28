// Exploratory containment on the full, unmodified return stack.
// The only new surfaces are the stationary receiver cheeks.
import {stack} from '../../compact-room/index.mjs';
import {createPoweredRoomPhysics} from '../room.mjs';
import {barrelFeed} from '../../m18/feed.mjs';
import {attachCheeks} from './cheeks.mjs';

async function trial(bit, word, cheeks) {
  const feed = barrelFeed({x: -0.004, y: 0.072, leftExtension: 0.04});
  const rig = await createPoweredRoomPhysics({
    bit,
    power: stack,
    feed: (world, b) => {
      attachCheeks(world, b, cheeks);
      return feed(world, b);
    },
  });
  try {
    for (const inlet of word) {
      if (inlet === 'h') rig.drop('B', 'helper');
      else rig.drop('C', inlet);
      while (rig.status === 'running') rig.step();
      if (rig.status === 'fail') break;
    }
    console.log(JSON.stringify({bit, word, cheeks, pass: rig.status === 'pass', history: rig.history}));
  } finally {
    rig.dispose();
  }
}
const [start, word] = process.argv.slice(2);
if (start && !['0', '1'].includes(start)) throw Error('Invalid start');
if (word && !['hSL', 'hSSLLL'].includes(word)) throw Error('Unknown word');
for (const bit of start ? [Number(start)] : [0, 1]) {
  if (!word || word === 'hSL')
    for (const cheeks of [0.027, 0.026, 0.028]) await trial(bit, 'hSL', cheeks);
  if (!word || word === 'hSSLLL') await trial(bit, 'hSSLLL', 0.027);
}
