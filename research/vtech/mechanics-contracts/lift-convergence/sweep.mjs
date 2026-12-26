import assert from 'node:assert/strict';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
const repo=resolve(process.argv[2]??'.');
const pin=JSON.parse(readFileSync(new URL('./source-pin.json',import.meta.url)));
for(const [path,hash] of Object.entries(pin.files))
 assert.equal(createHash('sha256').update(readFileSync(resolve(repo,path))).digest('hex'),hash,path);
const version=JSON.parse(readFileSync(resolve(repo,'node_modules/@dimforge/rapier3d-compat/package.json'))).version;
assert.equal(version,'0.20.0');
const {makeExperiment}=await import(pathToFileURL(resolve(repo,'src/simulator/catalog.js')));
const {physicalWorld}=await import(pathToFileURL(resolve(repo,'src/backends/physical.js')));
const runs=[];
for(const hz of [960,1920]) for(let phase=0;phase<8;phase++){
 const experiment=makeExperiment({component:'ferry'});
 const {circuit,marble}=experiment;
 const world=await physicalWorld(circuit,{timestep:1/hz});
 try{
  const waitSteps=phase*9*hz/8;
  assert.ok(Number.isInteger(waitSteps));
  for(let j=0;j<waitSteps;j++) world.step();
  world.addMarble(marble);
  let previous=world.snapshot(marble.id);
  experiment.resetObservation(previous.time);
  const sample=(s,tick)=>({tick,position:s.position,velocity:s.velocity});
  const samples=[sample(previous,0)];
  const start=previous;let current=previous,result=null,peak=previous.position[1],tick=0;
  for(let i=1;i<=20*hz+1;i++){
   world.step();tick=i;current=world.snapshot(marble.id);
   for(const x of [...current.position,...current.velocity]) assert.ok(Number.isFinite(x));
   peak=Math.max(peak,current.position[1]);
   result=experiment.observe(previous,current);
   if(i%(hz/10)===0||result) samples.push(sample(current,i));
   if(result)break;
   previous=current;
  }
  assert.ok(result,'Missing source terminal observation');
  const kinetic=s=>marble.mass*s.velocity.reduce((a,x)=>a+x*x,0)/2;
  runs.push({hz,phase,waitSteps,waitSeconds:waitSteps/hz,pocketPhase:phase/8,status:result.status,output:result.output,ticks:tick,elapsed:tick/hz,peakHeight:peak,
   potentialChangeJ:marble.mass*9.81*(current.position[1]-start.position[1]),translationalKineticChangeJ:kinetic(current)-kinetic(start),samples});
  console.error(hz,phase,result.status,tick/hz,peak);
 }finally{world.dispose();}
}
console.log(JSON.stringify({scope:'Original approximate ferry solver, not stock qualification or measured power',commit:pin.commit,rapier:version,runs},null,2));
