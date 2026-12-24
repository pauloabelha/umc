import assert from 'node:assert/strict';
import {makeCPU,assemble,loadCPU,BitCPU,PROGRAMS,HALT} from './bit-cpu.mjs';
const receipts=[];
for(const strategy of ['replicated','caller-return','shared-alu','shared-decode']){
 const c=makeCPU({strategy});let tests=0,crossings=0,max=0;
 function ref(w,pc,data){const inst=w[pc],v=(data>>inst.addr)&1;if(inst.op===0)return {pc:null,halt:true,data};if(inst.op===1)return {pc:inst.lo,halt:false,data};return {pc:v?inst.hi:inst.lo,halt:false,data:inst.op===3?data^(1<<inst.addr):data};}
 function canonical(m,w,expected){assert.deepEqual(m.bits,loadCPU(c,w,expected.data));assert.deepEqual(m.observe(),expected);}
 function check(w,data,maxInstructions=40,start=0){const machine=new BitCPU(c,loadCPU(c,w,data));machine.cursor=c.entries[start];let state=machine.observe();for(let k=0;k<maxInstructions&&!state.halt;k++){const expected=ref(w,state.pc,state.data);const before=machine.crossings;state=machine.instruction();canonical(machine,w,expected);tests++;crossings+=machine.crossings-before;max=Math.max(max,machine.crossings-before);}return state;}
 for(const [name,src] of Object.entries(PROGRAMS))for(let d=0;d<16;d++){const r=check(assemble(c,src),d);assert.equal(r.halt,true);assert.equal(r.data,name==='increment'?(d+1)%16:name==='decrement'?(d+15)%16:name==='zero'?d&14:d);}
 for(let pc=0;pc<c.slots;pc++)for(let op=0;op<4;op++)for(let addr=0;addr<4;addr++)for(let lo=0;lo<8;lo++)for(let hi=0;hi<8;hi++)for(let data=0;data<16;data++){const w=Array.from({length:8},()=>({op:0,addr:0,lo:0,hi:0}));w[pc]={op,addr,lo,hi};check(w,data,1,pc);}
 const w=assemble(c,PROGRAMS.increment);const broken={...c,wire:c.wire.slice()};const src=c.entries[0];broken.wire[(src>>1)*3+2]=HALT;
 const m=new BitCPU(broken,loadCPU(c,w,0));assert.notDeepEqual(m.instruction(),ref(w,0,0));
 receipts.push({strategy,sites:c.initial.length,wires:c.wire.length,romBits:8*(2+c.aw+2*c.pw),dataBits:c.dataBits,checkedInstructionBoundaries:tests,totalCrossings:crossings,maxCrossingsPerInstruction:max,brokenWireRejected:true});
}
console.log(JSON.stringify(receipts,null,2));
