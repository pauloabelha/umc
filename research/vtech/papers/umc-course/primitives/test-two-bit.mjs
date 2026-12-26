import assert from 'node:assert/strict';
import {initial,expected,fromNative,circuits,ENTER_A,UNUSED} from './two-bit.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../engine/one-barrel-net.mjs';
import {crossSL} from '../engine/sl-network.mjs';
import {elaborateRoom,nativeEventPath} from '../engine/room-topology.mjs';
const room=elaborateRoom();
const schedules=[{priority:'control',idle:'hold'},{priority:'helper',idle:'drain'},...Array.from({length:100},(_,i)=>({priority:'random',idle:['hold','drain','random'][i%3],seed:i+1}))];
let runs=0,calls=0,contacts=0;
for(const name of Object.keys(circuits))for(let n=0;n<4;n++)for(const s of schedules){
 const cfg=initial(name,n),native=new OneBarrelNet(cfg.wire,cfg.initial,cfg.entry,{...s,terminalCount:3}),q=cfg.initial.slice();
 let cursor=cfg.entry,value=n;
 for(let lap=0;lap<(name==='counter'?12:1);lap++){
  let budget=8;
  do {
   assert(--budget>0);const ideal=crossSL(cfg.wire,q,cursor);
   const actual=native.step(e=>{assert(nativeEventPath(room,e).length>0);contacts++});
   compareCrossing(ideal,actual);cursor=ideal.next;calls++;
   assert(equalBits(q,native.bits));assert.notEqual(cursor,UNUSED);native.balance();
  }while(cursor>=0&&cursor!==ENTER_A);
  const e=expected(name,value);assert.equal(cursor,e.exit);assert.equal(fromNative(q),e.value);
  value=e.value;
 }
 assert.equal(native.contacts+native.debt,native.baseCost);
 runs++;
}
console.log(JSON.stringify({runs,calls,contacts,schedules:schedules.length,scope:'direct two-switch circuit; conditional VTech-Net, not stock physics'},null,2));
