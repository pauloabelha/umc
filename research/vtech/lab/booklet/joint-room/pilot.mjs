import {createJointRoom} from './bank.mjs';
export async function run(opts) {
  const {word = 'hL', offset = 0} = opts;
  if (!/^h[LS]+$/.test(word)) throw Error('Preload one helper then use L or S');
  const rig = await createJointRoom(opts);
  try {
    for (const c of word) {
      rig.drop(c === 'h' ? 'B' : 'C', c === 'h' ? 'helper' : c, c === 'h' ? 0 : offset);
      while (rig.status === 'running') rig.step();
      if (rig.status === 'fail') break;
    }
    return {opts, drives: rig.returnExp.bodies.filter((b) => b.drive).length, history: rig.history};
  } finally {
    rig.dispose();
  }
}
if (process.argv[1]?.endsWith('/joint-room/pilot.mjs'))
  for (const input of process.argv.slice(2)) console.log(JSON.stringify(await run(JSON.parse(input))));
