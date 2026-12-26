import assert from 'node:assert/strict';
import {assemble,OP} from '../../assemblyc.mjs';

/** Mathematical bit ISA reference, independent of the hardware elaborator. */
export function isaStep(program,state) {
  assert.ok(!state.halt);
  const {data,pc}=state,w=program[pc],b=(data>>w.addr)&1;
  if(w.op===OP.HALT)return {pc:null,halt:true,data};
  if(w.op===OP.JMP)return {pc:w.lo,halt:false,data};
  assert.ok(w.op===OP.TEST||w.op===OP.TGL);
  return {pc:b?w.hi:w.lo,halt:false,data:w.op===OP.TGL?data^(1<<w.addr):data};
}
export function runMarbly(m,{limit=10000}={}) {
  assert.equal(m.schema,'marbly-bit-isa/v1');
  const program=assemble(m.architecture,m.assembly),steps=[];
  let state={pc:0,halt:false,data:m.initialData};
  while(!state.halt){
    assert.ok(steps.length<limit,'Marbly execution budget');
    state=isaStep(program,state);steps.push(state);
  }
  return {steps,final:state};
}
