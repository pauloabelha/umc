import assert from 'node:assert/strict';
import fs from 'node:fs';
import {compileMarbleCToMarbly,compileMarblyToUMC,compileUMCToVTech,runUMC,runVTech,compareUMCVTech,schedules} from '../engine/vertical-slices/harness.mjs';
import {roomEdges,elaborateRoom,nativeEventPath} from '../engine/room-topology.mjs';
import {checkTemplate,makeChecker} from './traversal-checker.mjs';
import bit from '../lessons/bit.mjs';
import not from '../lessons/not.mjs';
const template=elaborateRoom();
const t=checkTemplate(template);
for(const {from,to} of roomEdges)t.traverse(from,to);
let first=null,firstCrossing=null;const firstCall=[];const rows=[];
for(const lesson of [bit,not])for(const input of lesson.inputs){
 const m=compileMarbleCToMarbly(lesson.source(input),lesson.arch),u=compileMarblyToUMC(m),v=compileUMCToVTech(u);
 const ideal=runUMC(u,{limit:1000000});
 for(const schedule of schedules){
  const c=makeChecker(v,template);
  const result=runVTech(v,schedule,{limit:1000000,observer:{
   contact(e){const route=nativeEventPath(template,e);if(first===null)first={v,e:structuredClone(e),route:[...route]};if(firstCrossing===null)firstCall.push({e:structuredClone(e),route:[...route]});c.contact(e,route);},
   crossing(e){if(firstCrossing===null)firstCrossing={...e};c.crossing(e);},receipt(){return {};}
  }});
  compareUMCVTech(ideal,result);
  rows.push({lesson:lesson.id,input,schedule,...c.finish(result)});
 }
}
const {v,e,route}=first;
const failures=[];
function reject(label,modify){
 const q=structuredClone(e),r=[...route];
 modify(q,r);
 assert.throws(()=>makeChecker(v,template).contact(q,r));
 failures.push(label);
}
reject('wrong component owner',q=>q.site=(q.site+1)%v.initial.length);
reject('wrong device ID',q=>q.part='D · data lever');
reject('discontinuous pre-state',q=>q.before.bit=1-q.before.bit);
reject('suppressed/extra data write',q=>q.room.bit=1-q.room.bit);
reject('wrong route ID',(_,r)=>r[0]=(r[0]+1)%template.routes.length);
reject('missing transport route',(_,r)=>r.pop());
assert.throws(()=>makeChecker(v,template).crossing({site:0}));failures.push('boundary without native contacts');
// First-exit cut: a helper still returning is a legal *later* idle
// contact, not legal within the active traversal after control exit.
const cut=makeChecker(v,template);
for(const x of firstCall)cut.contact(x.e,x.route);
const last=firstCall.at(-1).e;
assert.equal(last.room.control,'out2');assert.equal(last.room.helper,'sorter');
const late={site:last.site,idle:false,who:'helper',part:'X · material sorter',before:last.room,room:{...last.room,helper:'phase'}};
assert.throws(()=>cut.contact(late,template.chains.get('X.helper')),/first exit/);
failures.push('helper contact after first exit within active call');
// A topology mutation on an actual used segment must not survive expansion.
const broken={...template,routes:template.routes.map(q=>q.id===route[0]?{...q,to:'D.in'}:q)};
assert.throws(()=>makeChecker(v,broken).contact(e,route));failures.push('rerouted transport destination');
const sum=field=>rows.reduce((a,b)=>a+b[field],0);
const summary={cases:4,schedules:rows.length,crossings:sum('crossings'),nativeContacts:sum('contacts'),localTransportSegments:sum('transport'),endingDebt:sum('debt'),chargedContacts:sum('baseCost'),failures,rows};
assert.equal(summary.nativeContacts+summary.endingDebt,summary.chargedContacts);
fs.writeFileSync(new URL('component-receipt-results.json',import.meta.url),JSON.stringify(summary,null,2)+'\n');
console.log(JSON.stringify({...summary,rows:undefined},null,2));
