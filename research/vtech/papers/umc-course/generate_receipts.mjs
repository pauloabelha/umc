import {evaluate} from './source_reference.mjs';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {compileMarbleCToMarbly,compileMarblyToUMC,compileUMCToVTech,runMarbleC,runMarbly,runUMC,runVTech,compareMarblyUMC,compareUMCVTech,topology,schedules} from './engine/vertical-slices/harness.mjs';
import L_bit from './lessons/bit.mjs';
import L_loop from './lessons/loop.mjs';
import L_not from './lessons/not.mjs';
import L_and from './lessons/and.mjs';
import L_or from './lessons/or.mjs';
import L_nand from './lessons/nand.mjs';
import L_if from './lessons/if.mjs';
import L_adder from './lessons/adder.mjs';
import L_jump from './lessons/jump.mjs';
import L_inc from './lessons/inc.mjs';
import L_decjz from './lessons/decjz.mjs';
const lessons=[L_bit,L_loop,L_not,L_and,L_or,L_nand,L_if,L_adder,L_jump,L_inc,L_decjz];
const out=[];
for(const l of lessons){
 let sample, cases=0,replays=0,crossCount=0;
 for(const input of l.inputs){
 const source=l.source?.(input);
 const m=source?compileMarbleCToMarbly(source,l.arch):{schema:'marbly-bit-isa/v1',architecture:l.arch,assembly:l.assembly,initialData:input[0],variables:{x:{offset:0,width:1}}};
 const mr=runMarbly(m),umc=compileMarblyToUMC(m),u=runUMC(umc,{limit:1000000}),v=compileUMCToVTech(umc);
 assert.equal(mr.final.data,l.expected(input));compareMarblyUMC(m,mr,umc,u);
 if(source){const sr=evaluate(source);const actual=Object.entries(m.variables).reduce((a,[name,v])=>a+sr[name]*2**v.offset,0);assert.equal(actual,mr.final.data);}
 const chosen=JSON.stringify(input)===JSON.stringify(l.example); const micro=[]; const dataSites=new Map(); 
 for(let i=0;i<l.arch.dataBits;i++)for(const n of umc.hardware.copies['D'+i]){dataSites.set(n,i);dataSites.set(n+1,i);}
 const dataVisits=u.events.map((e,i)=>({...e,visit:i+1,dataIndex:dataSites.get(e.site)})).filter(e=>e.dataIndex!==undefined);
 const nativeData=[];
 const receipts=schedules.slice(0,3).map((s,k)=>{const observer=chosen&&k===0?{contact(e){if(micro.length<24)micro.push({...e});if(dataSites.has(e.site)&&!e.idle&&nativeData.length<36)nativeData.push({...e,dataIndex:dataSites.get(e.site)});},crossing(){},receipt(){return {}}}:null;const a=runVTech(v,s,{limit:1000000,observer});compareUMCVTech(u,a);replays++;return {priority:s.priority,idle:s.idle,contacts:a.contacts,debt:a.debt,baseCost:a.baseCost}});
 cases++;crossCount+=u.events.length;
 if(JSON.stringify(input)===JSON.stringify(l.example)){
 let last=0;
 const steps=u.boundaries.map((b,i)=>{const oldPc=i?u.boundaries[i-1].state.pc:0;const n=b.at-last;last=b.at;return {pc:oldPc,next:b.state.pc,halt:b.state.halt,data:b.state.data,visits:n}});
 sample={input,source,assembly:m.assembly,initial:m.initialData,variables:m.variables,final:mr.final.data,topology:topology(umc),steps,receipts,first:u.events.slice(0,8),last:u.events.slice(-3),wire:Array.from(umc.wire),initialBits:Array.from(umc.initial),events:u.events,micro,dataVisits,nativeData,dataSites:Object.fromEntries(dataSites)};
 }
 }
 const r={id:l.id,architecture:l.arch,cases,replays,crossCount,sample};out.push(r);console.log(l.id,cases,replays,crossCount,sample.topology.sites);
}
fs.writeFileSync(new URL('receipts.json',import.meta.url),JSON.stringify(out,null,2));
