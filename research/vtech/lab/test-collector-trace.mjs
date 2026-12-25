import assert from 'node:assert/strict';
import {CollectorTrace} from './collector-trace.mjs';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
import plan from './collector-source-pattern-housing-plan.json' with {type:'json'};
let cases=0,events=0,boundaries=0;
for(let a=0;a<8;a++)for(let b=0;b<8;b++){
 const machine=makeCollectorAdder(a,b,{plan}),t=new CollectorTrace(),actual=[];
 let event;
 while(machine.assembly.cursor){
  const preview=machine.assembly.peek();
  assert.equal(t.length,actual.length); // preview is not a committed event
  event=machine.assembly.step();assert.deepEqual(event,preview);
  actual.push(event);const log=t.append(event);
  assert.equal(log.visit,actual.length);
 }
 assert.equal(collectorAdderResult(machine,event),a+b);
 const records=t.snapshot();
 assert.deepEqual(records.map(({visit,boundary,...r})=>r),actual);
 const macros=records.filter(r=>r.boundary);
 assert.deepEqual(macros.map(r=>r.boundary),[...Array.from({length:b},()=>['DEC complete','INC complete']).flat(),'DEC underflow / HALT']);
 assert.equal(t.tail(40)[0].visit,actual.length);
 assert.equal(t.tail(40,true)[0].boundary,'DEC underflow / HALT');
 assert.ok(records.every((r,i)=>i===records.length-1? r.halted : r.next.component===records[i+1].component&&r.next.port===records[i+1].input));
 records[0].component='forged';assert.notEqual(t.snapshot()[0].component,'forged');
 cases++;events+=actual.length;boundaries+=macros.length;
}
console.log(JSON.stringify({cases,exactCommittedEvents:events,observedBoundaries:boundaries,sequenceAndStateExact:true,previewExcluded:true,scope:'component model, not Marbly or physical events'}));
