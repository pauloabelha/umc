import assert from 'node:assert/strict';
import {lessons,newRun} from './model.mjs';
let cases=0,crossings=0,contacts=0;
for(const l of lessons)for(const input of l.inputs)for(const s of [{priority:'control',idle:'hold',seed:7},{priority:'helper',idle:'drain',seed:11}]){
 const r=newRun(l,input,s);while(!r.done){const x=r.step();assert(x.events.length>0);}
 assert.equal(r.net.contacts+r.net.debt,r.net.baseCost);cases++;crossings+=r.net.calls;contacts+=r.net.contacts;
}
console.log(JSON.stringify({lessons:lessons.length,cases,crossings,contacts}));
