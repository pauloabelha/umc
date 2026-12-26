// Generate concrete inputs, not theorem claims, from the actual compiler
// and independent local UMC execution. No expected output is supplied
// to the execution engine; proof checker checks every actual event.
import {BitFlip} from './bit.mjs';
import {compileMarbleCToMarbly} from './compilers/marblec-to-marbly.mjs';
import {compileMarblyToUMC} from './compilers/marbly-to-umc.mjs';
import {runUMC} from './engines/umc.mjs';
import {runMarbly} from './engines/marbly.mjs';
import {compareMarblyUMC} from './harness.mjs';

const arr=xs=>'#['+Array.from(xs).join(', ')+']';
const cases=BitFlip.cases.map(input=>{
 const m=compileMarbleCToMarbly(BitFlip.source(input),BitFlip.architecture);
 const u=compileMarblyToUMC(m),r=runUMC(u);
 compareMarblyUMC(m,runMarbly(m),u,r);
 return {m,u,r,input};
});
const first=cases[0].u;
console.log('import FullImportInitialization\nnamespace UMC.Stack.BitFlip\nopen PriorArt.FullImportCheck');
console.log('def circuit : Compact := ⟨'+first.initial.length+', 2, '+arr(first.wire)+', '+arr(first.entries)+'⟩');
for(const {u,r,input} of cases){
 let prev=0,start=u.entry,bits=u.initial;
 for(const [j,b] of r.boundaries.entries()){
  const es=r.events.slice(prev,b.at);
  const events='#['+es.map(e=>'⟨'+[e.site,e.entrance==='L'?1:0,e.old,e.out,e.bit,e.next].join(', ')+'⟩').join(', ')+']';
  console.log('def receipt'+input.x+input.frame+j+' : GameReceipt := ⟨'+start+', '+arr(bits)+', '+events+', '+b.cursor+', '+arr(b.bits)+'⟩');
  start=b.cursor;bits=b.bits;prev=b.at;
 }
}
console.log('end UMC.Stack.BitFlip');
