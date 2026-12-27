import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS} from './catalog.mjs';
import {observedPort,receipt} from './trial-receipt.mjs';
const p=JSON.parse(readFileSync(new URL('./basin-protocol.json',import.meta.url))).center;
await initPhysics();
function make(field=9){const lab=createLab('m56',{sourceHandoff:'b01',...p});lab.field=field;lab.sigma=p.sigma;return lab;}
function execute(commands,field=9){
 const lab=make(field),queue=[...commands],slots=[];let refused=0;
 const bed=lab.strip.p(lab.strip.span,0)[1]-p.receiverClearance;
 for(let i=0;i<5/DT;i++){
  while(queue.length&&queue[0].at<=lab.time+DT/2){
   const x=queue.shift();
   if(!lab.drop(x.material,p.speed,x.offset,x.gap)){refused++;continue;}
   const b=lab.balls.at(-1);slots.push({b,prev:Object.values(b.body.translation()).map(v=>v/PITCH),events:[],start:lab.time,firstExit:null,expected:x.material==='metal'&&field>0?'far':'near'});
  }
  lab.step();
  for(const s of slots){const q=Object.values(s.b.body.translation()).map(v=>v/PITCH);const port=observedPort(s.prev,q,s.b.body.linvel().x,bed,p);if(port){if(s.firstExit===null)s.firstExit=lab.time;s.events.push(port);}s.prev=q;}
 }
 const r=receipt(queue.length,refused,slots,lab.time);lab.free();return r;
}
const one={material:'ordinary',at:0,offset:0,gap:.05};
assert.deepEqual(execute([one,one]),{requested:2,queued:0,refused:1,admitted:1,pending:0,correct:1,failed:0});
const pair=[{...one,offset:-.03},{material:'metal',at:.5,offset:.03,gap:.05}];
for(const field of [9,0])assert.deepEqual(execute(pair,field),{requested:2,queued:0,refused:0,admitted:2,pending:0,correct:2,failed:0});
const lab=make();
assert.equal(lab.drop('ordinary',.35,0,.30),true);
const expected=lab.strip.p(.04,-RADIUS-.012-.30,0);
assert.ok(Object.values(lab.balls[0].body.translation()).every((x,i)=>Math.abs(x/PITCH-expected[i])<1e-5));
assert.equal(lab.drop('metal',.35,0,.30),false);
lab.free();
// A preexisting marble can be clear of the nominal injection but overlap
// the selected approach-gap injection (and vice versa). The artificial
// pose below isolates only the admission predicate; it is not a trial.
for(const [relativeGap,accepted] of [[.70,false],[-.40,true]]){
 const bench=make();
 bench.drop('ordinary',.35,0,0);
 const q=bench.strip.p(.04,-RADIUS-.012-relativeGap,0);
 bench.balls[0].body.setTranslation({x:q[0]*PITCH,y:q[1]*PITCH,z:q[2]*PITCH},true);
 assert.equal(bench.drop('metal',.35,0,.30),accepted);
 bench.free();
}
const late={start:0,firstExit:4.01,events:['far'],expected:'far'};
assert.deepEqual(receipt(1,2,[late,{start:3,firstExit:null,events:[],expected:'near'}],4.5),{requested:5,queued:1,refused:2,admitted:2,pending:1,correct:0,failed:1});
assert.equal(receipt(0,0,[{...late,firstExit:1,events:['far','far']}],2).failed,1);
console.log('PASS: same-instant refusal, live pair, field-off pair, exact nonzero-gap spawn, late/duplicate and conservation receipts');
