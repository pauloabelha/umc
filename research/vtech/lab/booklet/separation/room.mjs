// Run the same eight-wheel room with a candidate rim and counterbalance.
import {center, createJointRoom, separatorProfile} from '../joint-room/bank.mjs';
export function fixture({bit, rim, balance = center.balance}) {
  return createJointRoom({...center, bit, optimize: true, barrel: {balance, rim}});
}
export async function room({word, bit, rim, balance = center.balance}) {
  const rig = await fixture({bit, rim, balance});
  try {
    for (const c of 'h' + word) {
      rig.drop(c === 'h' ? 'B' : 'C', c === 'h' ? 'helper' : c);
      while (rig.status === 'running') rig.step();
      if (rig.status === 'fail') break;
    }
    return {word, bit, rim, balance, history: rig.history};
  } finally {
    rig.dispose();
  }
}
if (process.argv[1]?.endsWith('/separation/room.mjs')) {
  for (const task of process.argv.slice(2)) console.log(JSON.stringify(await room(JSON.parse(task))));
}

// Keep requests ordered. Each row has one and only one initial preload.
export function* trials() {
  for (const word of ['SSLL', 'LLLLLLL'])
    yield {stage: 'original', word, bit: 0, rim: 0.23, balance: 2.5};
  yield {stage: 'pilot', word: 'LLLLLLL', bit: 0, rim: 0.35, balance: 2.5};
  for (const balance of [2.5, 2.6, 2.7])
    for (const bit of [0, 1])
      for (const word of ['SSLL', 'LLLLLLL']) yield {stage: 'repeat', word, bit, rim: 0.4, balance};
  for (const rim of [0.35, 0.4, 0.45])
    for (const balance of [2.5, 2.6, 2.7])
      for (const bit of [0, 1]) yield {stage: 'grid', word: 'LLSS', bit, rim, balance};
  for (const bit of [0, 1])
    for (const word of ['SLLSLSS', 'LSSLLSL']) yield {stage: 'holdout', word, bit, ...separatorProfile};
}
