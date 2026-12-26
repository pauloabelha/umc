import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
const repo=resolve(process.argv[2]);
const pin=JSON.parse(readFileSync(new URL('./source-pin.json',import.meta.url)));
for(const [path,hash] of Object.entries(pin.files))if(path!=='src/backends/physical.js')assert.equal(createHash('sha256').update(readFileSync(resolve(repo,path))).digest('hex'),hash);
assert.equal(JSON.parse(readFileSync(resolve(repo,'node_modules/@dimforge/rapier3d-compat/package.json'))).version,'0.20.0');
const {makeExperiment}=await import(pathToFileURL(resolve(repo,'src/simulator/catalog.js')));
const {physicalWorld}=await import(pathToFileURL(resolve(repo,'src/backends/physical.js')));
const rows=[];
const archived=['phase-receipt.json','followup-receipt.json'].flatMap(f=>JSON.parse(readFileSync(new URL('../lift-convergence/'+f,import.meta.url))).runs);
for(const [hz,phase] of [[960,1],[1920,1],[3840,4],[7680,4]]){
 const ref=archived.find(x=>x.hz===hz&&x.phase===phase);
 const e=makeExperiment({component:'ferry'}),w=await physicalWorld(e.circuit,{timestep:1/hz});
 try{
  for(let i=0;i<ref.waitSteps;i++)w.step();
  w.addMarble(e.marble);let previous=w.snapshot(e.marble.id);e.resetObservation(previous.time);
  const record=(s,k)=>({k,p:s.position,v:s.velocity,...w.diagnostics(e.marble.id)});
  const records=[record(previous,0)],samples=[{tick:0,position:previous.position,velocity:previous.velocity}];
  let result,tick=0,peak=previous.position[1];
  for(let i=1;i<=20*hz+1;i++){
   w.step();tick=i;const s=w.snapshot(e.marble.id);peak=Math.max(peak,s.position[1]);records.push(record(s,i));
   result=e.observe(previous,s);if(i%(hz/10)===0||result)samples.push({tick:i,position:s.position,velocity:s.velocity});
   if(result)break;previous=s;
  }
  let matches=result?.status===ref.status&&result?.output===ref.output&&tick===ref.ticks&&peak===ref.peakHeight&&JSON.stringify(samples)===JSON.stringify(ref.samples);
  rows.push({hz,phase,waitSteps:ref.waitSteps,status:result?.status,output:result?.output,tick,peak,matchesFrozen:matches,records});
  console.error(hz,phase,result?.status,tick,peak,'matches frozen:',matches);
 }finally{w.dispose();}
}
console.log(JSON.stringify({rows}));
