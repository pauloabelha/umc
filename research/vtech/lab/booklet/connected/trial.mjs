import {buildBoard} from './board.mjs';
export async function trial(opts) {
  const {word = 0, count = 1, verbose = false, limit = Infinity} = opts;
  const rig = await buildBoard(word, opts);
  try {
    for (let i = 0; i <= count; i++) {
      rig.drop(i ? 'C' : 'B', i ? 'in' : 'helper', opts.offset ?? 0);
      while (rig.status === 'running') {
        const n = rig.events.length;
        rig.step();
        if (verbose && rig.events.length > n)
          for (const e of rig.events.slice(n)) console.error(e.tick, e.id, e.port);
        if (verbose && rig.tick % 9600 === 0)
          console.error(
            rig.tick,
            rig
              .snapshot()
              .balls.map((b) => b.position.map((x) => x.toFixed(3)).join(','))
              .join('  '),
          );
        if (rig.tick >= limit)
          return {opts, history: rig.history, incomplete: rig.events, positions: rig.snapshot().balls};
      }
      if (rig.status === 'fail') break;
    }
    return {opts, history: rig.history};
  } finally {
    rig.dispose();
  }
}
if (process.argv[1]?.endsWith('/connected/trial.mjs'))
  for (const arg of process.argv.slice(2)) console.log(JSON.stringify(await trial(JSON.parse(arg))));
