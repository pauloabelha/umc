import assert from 'node:assert/strict';
import {BitCPU,HALT} from '../../bit-cpu.mjs';

/** Actual flat UMC-IR, stops only on its own exit. The frame is decoded
 * solely at architectural checkpoints from the actual retained switches. */
export function runUMC(umc,{limit=10000}={}) {
  assert.equal(umc.schema,'umc-sl/v1');
  const cpu={...umc.hardware,wire:umc.wire,entries:umc.entries};
  const m=new BitCPU(cpu,umc.initial),events=[],boundaries=[];
  m.cursor=umc.entry;
  while(m.cursor>=0){
    assert.ok(events.length<limit,'UMC execution budget');
    events.push(m.step());
    if(m.cursor===HALT||m.pcByEntry.has(m.cursor)){
      boundaries.push({at:events.length,cursor:m.cursor,state:m.observe(),bits:m.bits.slice()});
    }
  }
  assert.equal(m.cursor,HALT,'UMC fault instead of HALT');
  return {initial:umc.initial.slice(),events,boundaries,final:m.observe(),cursor:m.cursor};
}
