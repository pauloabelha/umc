// Keep the complete physical assembly and single launch in one source of truth.
// A guard on the historical source prevents an unnoticed change of apparatus.
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';

const original = new URL('../counter-first-return-taper/replay.mjs', import.meta.url);
const source = readFileSync(original, 'utf8');
const digest = createHash('sha256').update(source).digest('hex');
if (digest !== '4c91eb4ec60a1418ee26c924dbfa62786d5f2a1cf6942eb0ecb1e516cc80caf5') {
  throw Error('Taper source changed');
}
if (process.env.PREFLIGHT === '1') throw Error('Run preflight in counter-first-return-taper');
const rapier = import.meta.resolve('@dimforge/rapier3d-compat');
const cut = source.indexOf('    for(let tick=1;tick<=48*hz;tick++){');
if (cut < 0) throw Error('Missing original step loop');
// Only import locations and the invocation signature change before the loop.
const setup = source.slice(0, cut)
  .replace(/from '(\.\.?\/[^']+)'/g, (_, path) => "from '" + new URL(path, original).href + "'")
  .replaceAll('import.meta.url', JSON.stringify(original.href))
  .replace("import.meta.resolve('@dimforge/rapier3d-compat')", JSON.stringify(rapier))
  .replace('async function run(initial,hz,', 'export async function run(monitor,initial,hz,');
const extension = `
    return monitor({initial,hz,control,world,id,before,read,mouths,terminalPort,
      crestPort,tier2in,tier2out,tier3in,tier3out,tier4in,tier4out,
      sampleCrossing,incoming,route});
  } finally { world.dispose(); }
}
`;
export const {run} = await import('data:text/javascript;base64,' +
  Buffer.from(setup + extension).toString('base64'));
