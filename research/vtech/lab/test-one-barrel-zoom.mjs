import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {OneBarrelNet,roomStart,roomTick,roomCollect,roomTravel,compareCrossing,equalBits} from './one-barrel-net.mjs';
import {captureCheckpoint,zoomInstruction} from './umc-zoom.mjs';
import {makeCPU,BitCPU,loadCPUImage,HALT} from './bit-cpu.mjs';
import {compileMarbleGame} from './marblec-game.mjs';
import {INPUT} from './cpu-tic-tac-toe.mjs';

const rows=readFileSync(process.argv[2], 'utf8').trim().split('\n');
const decode=s=>{const [control,helper,b,c,h]=s.split(',');return {control,helper,bit:+b,cPhase:+c,hPhase:+h};};
const encode=s=>s?[s.control,s.helper,s.bit,s.cPhase,s.hPhase].join(','):'-';
for(const row of rows){
 const [op,input,a,b]=row.split('|');
 if(op==='tick')assert.equal(encode(roomTick(decode(input),+a===1)?.room),b,row);
 else if(op==='collect'){const p=roomCollect(decode(input));assert.equal(p?[p.channel,p.bit,p.stage].join(','):'-',a,row);}
 else if(op==='start')assert.equal(encode(roomStart(...input.split(',').map(Number))),a,row);
 else assert.fail('Invalid native transition row');
}
assert.equal(rows.length,1956);console.log('PASS exact native Lean transition correspondence:',rows.length,'rows');
let local=0;
for(const line of [0,1])for(const b of [0,1])for(const r of [0,1,2])for(let word=0;word<2**14;word++){
 let j=0;const x=roomTravel(line,b,r,()=>Boolean(word&(1<<j++)));
 assert.equal(x.channel,line?2:b);assert.equal(x.bit,1-b);assert.equal(x.n+x.stage,(line?12:2)+r);local++;
}
console.log('PASS all 12 rooms × 14-bit priority words:',local);

// A wrong wire and a corrupt boundary are rejected; no ideal result is fed
// into room navigation. The replay must not repair either fault.
{
 const wire=Int32Array.of(2,2,2,-2,-2,-2),bits=Uint8Array.of(0,1);
 const w=new OneBarrelNet(wire,bits,0,{idle:'hold'});const e=w.step();
 assert.equal(e.next,2);assert.equal(w.bits[0],1);
 const corrupt=wire.slice();corrupt[0]=1;
 const x=new OneBarrelNet(corrupt,bits,0);
 assert.throws(()=>compareCrossing(e,x.step()),/Crossing disagreement: next/);
 const s=w.snapshot();s.stages[0]=2;
 assert.throws(()=>OneBarrelNet.restore(wire,s),/Malformed pending-helper index/);
 const delayed=new OneBarrelNet(Int32Array.of(0,0,1),Uint8Array.of(0),1,{priority:'control',idle:'hold'});
 const a=delayed.step();assert.equal(a.next,1);assert.equal(delayed.debt,2);
 const previous=delayed.snapshot();const restored=OneBarrelNet.restore(delayed.wire,previous,{priority:'control',idle:'hold'});
 assert.equal(restored.stages[0],2);const q=restored.step();
 assert.equal(q.old,1);assert.equal(q.bit,0);assert.equal(restored.contacts+restored.debt,24);
}
{
 const expected=roomTravel(1,0,2,()=>false);
 const attempt=roomTravel(1,0,2,()=>false,e=>{e.room.control='out1';e.room.bit=1;e.before.helper='out2';});
 assert.deepEqual(attempt,expected,'Observers must not steer the active room');
}
console.log('PASS corrupted wire, checkpoint, retained pending return and observer-isolation regression');

const cpu=makeCPU({dataBits:32,slots:128,strategy:'shared-alu'}),compiled=compileMarbleGame(cpu),initial=loadCPUImage(cpu,compiled.rom,0);
assert.equal(cpu.initial.length,165760);
let visited=0,checkpoints=0,zooms=0,moves=0;
for(const [index,squares] of [[0,[4,0,8,1,7,2]],[1,[0,4,1,5,2]],[2,[0,1,2,4,3,5,7,6,8]],[3,[4,4,0,8]]]){
 const ideal=new BitCPU(cpu,initial);
 const schedule={seed:index+100,priority:['random','control','helper','random'][index],idle:['random','hold','drain','random'][index]};
 const lower=new OneBarrelNet(cpu.wire,initial,cpu.entries[0],schedule);
 for(const square of squares){
  for(const [j,bit] of INPUT.entries()){const i=cpu.copies['D'+bit][0],v=(square>>j)&1;ideal.bits[i]=ideal.bits[i+1]=v;lower.externalBit(i,v);lower.externalBit(i+1,v);}
  ideal.cursor=cpu.entries[0];lower.externalLaunch(cpu.entries[0]);let lim=1000000;
  do{
   const atEntry=ideal.pcByEntry.has(ideal.cursor);if(atEntry&&checkpoints%17===0){
    const start=captureCheckpoint(ideal,lower),before=lower.snapshot();
    const report=zoomInstruction(cpu,start);
    assert.equal(report.runs.length,5);assert.deepEqual(lower.snapshot(),before);
    zooms++;
   }
   const anticipated=ideal.step(),observed=lower.step();compareCrossing(anticipated,observed);visited++;
   if(ideal.cursor===HALT||ideal.pcByEntry.has(ideal.cursor)){assert.equal(lower.cursor,ideal.cursor);assert.ok(equalBits(ideal.bits,lower.bits));checkpoints++;}
   if(--lim===0)throw Error('move exceeded limit');
  }while(ideal.cursor>=0);
  assert.equal(lower.cursor,HALT);lower.balance();moves++;
 }
 assert.equal(lower.contacts+lower.debt,lower.baseCost);
 console.log('PASS complete input sequence',squares.join(','),schedule,'calls',lower.calls,'contacts',lower.contacts,'owed',lower.debt);
}
console.log(JSON.stringify({moves,idealCrossings:visited,fullBoundaryChecks:checkpoints,fiveScheduleZooms:zooms,sites:cpu.initial.length}));
