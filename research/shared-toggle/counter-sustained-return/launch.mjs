// Reuse fixture B byte-for-byte through world construction; replace only observations.
import {readFileSync, writeFileSync, unlinkSync} from 'node:fs';
import {createHash, randomUUID} from 'node:crypto';
import {pathToFileURL} from 'node:url';
const prior = readFileSync(new URL('../counter-first-return-taper/replay.mjs',import.meta.url),'utf8');
const digest=createHash('sha256').update(prior).digest('hex');
if(digest!=='4c91eb4ec60a1418ee26c924dbfa62786d5f2a1cf6942eb0ecb1e516cc80caf5')throw Error('B fixture changed');
const cut=prior.indexOf("  const inlet=circuit.port('bit-0','in')");
if(cut<0)throw Error('B fixture boundary missing');
const file=new URL('./.pinned-'+randomUUID()+'.mjs', import.meta.url);
try{
  writeFileSync(file, "import {observeSustained} from './observe.mjs';\n"+prior.slice(0,cut)
    .replace("from './route.mjs';","from '../counter-first-return-taper/route.mjs';")+
    "\n return observeSustained({circuit,physicalWorld,route,initial,hz,control,docks,sampleCrossing});\n}\n"+
    "console.log(JSON.stringify(await run(Number(process.argv[3]),Number(process.argv[4]),process.argv[5]),null,2));\n");
  await import(pathToFileURL(file.pathname));
} finally {unlinkSync(file);}
