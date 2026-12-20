// Exact B circuit construction and sustained observer, plus one time-zero phase adapter.
import {readFileSync, writeFileSync, unlinkSync} from 'node:fs';
import {createHash, randomUUID} from 'node:crypto';
function pinned(path,hash){
  const data=readFileSync(new URL(path,import.meta.url),'utf8');
  if(createHash('sha256').update(data).digest('hex')!==hash)throw Error('Pinned input changed: '+path);
  return data;
}
const fixture=pinned('../counter-first-return-taper/replay.mjs','4c91eb4ec60a1418ee26c924dbfa62786d5f2a1cf6942eb0ecb1e516cc80caf5');
pinned('../counter-sustained-return/observe.mjs','db474ca6ad1f760682a1fdbb1629a3948464e259ee49601f9146993bc33ff58d');
const ix=Number(process.argv[3]), rows=JSON.parse(readFileSync(new URL('./cases.json',import.meta.url),'utf8'));
if(!Number.isInteger(ix)||ix<0||ix>=rows.length)throw Error('Run one frozen row 0–9');
const row=rows[ix], boundary="  const inlet=circuit.port('bit-0','in')", cut=fixture.indexOf(boundary);
if(cut<0)throw Error('B fixture boundary missing');
const file=new URL('./.phase-'+randomUUID()+'.mjs',import.meta.url);
const prefix="import {observeSustained} from '../counter-sustained-return/observe.mjs';\n"+
  "import {fixedPhaseWorld} from './drive-phase.mjs';\n";
const invoke="return observeSustained({circuit,physicalWorld:fixedPhaseWorld(physicalWorld,row.phaseSeconds),"+
  "route,initial,hz,control,docks,sampleCrossing});\n}\n"+
  "console.log(JSON.stringify(await run(row.initial,row.hz,row.control),null,2));\n";
try{
  const isolated=fixture.slice(0,cut).replace("from './route.mjs';","from '../counter-first-return-taper/route.mjs';");
  writeFileSync(file,prefix+'const row='+JSON.stringify(row)+';\n'+isolated+'\n'+invoke);
  await import(file.href);
}finally{unlinkSync(file);}
