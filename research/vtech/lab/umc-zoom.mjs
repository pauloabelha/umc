// Observer-only debugger. The two cloned simulators start at the same captured
// checkpoint. Neither simulator uses the other's trace to choose a destination.
import {BitCPU,HALT} from './bit-cpu.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from './one-barrel-net.mjs';

function ensure(ok,msg){if(!ok)throw Error(msg);}
export function captureCheckpoint(ideal,lower){
 const {cursor,bits,crossings}=ideal;
 ensure(cursor===lower.cursor&&crossings===lower.calls&&equalBits(bits,lower.bits),'Cannot capture inconsistent layer state');
 ensure(ideal.pcByEntry.has(cursor),'Capture only at a real ISA entry');
 return {ideal:{cursor,bits:bits.slice(),crossings},lower:lower.snapshot(),pc:ideal.pcByEntry.get(cursor)};
}
export function zoomInstruction(cpu,checkpoint,schedules=[
 {seed:7,priority:'control',idle:'hold'},
 {seed:11,priority:'helper',idle:'drain'},
 {seed:6517,priority:'random',idle:'random'},
 {seed:78343,priority:'random',idle:'hold'},
 {seed:281117,priority:'random',idle:'random'}
],limit=100000){
 ensure(schedules.length>0,'At least one admissible scheduling policy is required');
 const runs=[];
 for(const schedule of schedules){
  const ideal=new BitCPU(cpu,checkpoint.ideal.bits);
  ideal.cursor=checkpoint.ideal.cursor;ideal.crossings=checkpoint.ideal.crossings;
  const lower=OneBarrelNet.restore(cpu.wire,checkpoint.lower,schedule);
  ensure(ideal.pcByEntry.get(ideal.cursor)===checkpoint.pc,'Invalid checkpoint entry');
  ensure(lower.cursor===ideal.cursor&&equalBits(lower.bits,ideal.bits),'Start states disagree');
  const firstRoom=[],lastRoom=[];
  const startDebt=lower.debt,startContacts=lower.contacts,startIdle=lower.idleContacts,startBase=lower.baseCost;
  let n=0;
  do{
   ensure(++n<=limit,'No next instruction boundary in replay budget');
   lastRoom.length=0;
   const e=ideal.step(),q=lower.step(contact=>lastRoom.push(contact));
   compareCrossing(e,q);
   if(n===1)firstRoom.push(...lastRoom);
  }while(ideal.cursor>=0&&!ideal.pcByEntry.has(ideal.cursor));
  ensure(ideal.cursor===HALT||ideal.pcByEntry.has(ideal.cursor),'Unexpected terminal instead of instruction boundary');
  ensure(lower.cursor===ideal.cursor&&equalBits(lower.bits,ideal.bits),'Entire endpoint retained memory disagrees');
  lower.balance();
  const contacts=lower.contacts-startContacts,base=lower.baseCost-startBase;
  ensure(contacts+lower.debt===base+startDebt,'Replay interval contact potential mismatch');
  runs.push({schedule,sourcePC:checkpoint.pc,targetPC:ideal.cursor===HALT?null:ideal.pcByEntry.get(ideal.cursor),
   crossings:n,contacts,baseCost:base,startDebt,endDebt:lower.debt,idleContacts:lower.idleContacts-startIdle,
   retainedBits:ideal.bits.length,terminal:ideal.cursor===HALT,outcome:ideal.observe(),firstRoom,lastRoom:[...lastRoom]});
 }
 for(const r of runs)ensure(JSON.stringify(r.outcome)===JSON.stringify(runs[0].outcome)&&r.crossings===runs[0].crossings,'Projection differs between schedules');
 return {sourcePC:checkpoint.pc,runs};
}
