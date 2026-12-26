// Independent, streaming L1 trace checker. No calls to roomTick, roomTravel,
// or ideal evaluator. The observer is downstream of execution.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
const names=['B','X','C','H','D','S0','S1'];
const piece=(p,w)=>({barrel:'B',sorter:'X',phase:w==='control'?'C':'H',mouth:'D',arm0:'S0',arm1:'S1',out0:'exit0',out1:'exit1',out2:'exit2'})[p];
const leaf=(s,d)=>7*s+names.indexOf(d);
const terminal=p=>({out0:0,out1:1,out2:2})[p];
const at=(line,b,r)=>({control:line?'barrel':'mouth',helper:r===0?'barrel':r===1?'phase':'sorter',bit:b,cPhase:0,hPhase:r?1:0});
const stage=s=>s.helper==='barrel'&&s.hPhase===0?0:s.helper==='phase'&&s.hPhase===1?1:s.helper==='sorter'&&s.hPhase===1?2:null;
function local(before,w) {
 const b={...before};
 if(before.control==='barrel'&&before.helper==='barrel'){
  assert.equal(w,'both','joint discharge has priority');b.control=b.helper='sorter';
  return {after:b,device:'B',from:'B.out',to:'X.in'};
 }
 assert.ok(w==='control'||w==='helper','invalid visitor');
 const d=piece(before[w],w);
 let from,to;
 switch(d){
 case 'X':
  b[w]='phase';from='X.'+w;to=(w==='control'?'C':'H')+'.in';break;
 case 'C':
  assert.equal(w,'control');b.cPhase=1-before.cPhase;
  b.control=before.cPhase?'out2':'barrel';from=before.cPhase?'C.exit':'C.return';to=before.cPhase?'Lexit.in':'B.in';break;
 case 'H':
  assert.equal(w,'helper');b.hPhase=1-before.hPhase;
  b.helper=before.hPhase?'barrel':'mouth';from=before.hPhase?'H.return':'H.data';to=before.hPhase?'B.in':'D.in';break;
 case 'D':
  b.bit=1-before.bit;b[w]=before.bit?'arm1':'arm0';from=before.bit?'D.right':'D.left';to=before.bit?'S1.in':'S0.in';break;
 case 'S0': case 'S1':
  b[w]=w==='control'?(d==='S0'?'out0':'out1'):'barrel';from=d+'.'+w;to=w==='control'?(d==='S0'?'0.in':'1.in'):'B.in';break;
 default: throw Error('visitor cannot act at '+d);
 }
 return {after:b,device:d,from,to};
}
// Check all routes in the template separately from their execution.
export function checkTemplate(t){
 const children=new Map(t.pieces.map(p=>[p.id,p]));
 const byOut=new Map();
 for(const e of t.routes){
  assert.ok(!byOut.has(e.from),'duplicate route source');
  byOut.set(e.from,e);
  for(const [port,kind] of [[e.from,'outputs'],[e.to,'inputs']]){
   const [id,p]=port.split('.');
   assert.ok(children.get(id)?.[kind].includes(p),'undeclared port');
  }
 }
 return {
  traverse(from,to){
   const ids=[];let cursor=from;
   for(let i=0;i<t.routes.length;i++){
    const e=byOut.get(cursor);assert.ok(e,'missing transport segment');
    ids.push(e.id);
    if(e.to===to){assert.deepEqual(ids,t.chains.get(from),'route chain mismatch');return ids;}
    const [id]=e.to.split('.');const ch=children.get(id);
    assert.equal(ch.role,'merge','route encounters nontransport child');
    assert.deepEqual(ch.outputs,['out']);cursor=id+'.out';
   }
   throw Error('transport chain does not terminate');
  }
 };
}
export function makeChecker(native,template) {
 const bits=Uint8Array.from(native.initial),stages=new Uint8Array(bits.length);
 const {traverse}=checkTemplate(template);
 const hash=createHash('sha256');
 let cursor=native.entry,active=null,contacts=0,crossings=0,transport=0,baseCost=0,debt=0;
 const seen=new Set(),boundaries=[],entries=new Set(native.entries);
 const counters=Object.fromEntries(names.map(x=>[x,0]));
 return {
 contact(e,reportedRoutes){
  assert.ok(Number.isInteger(e.site)&&e.site>=0&&e.site<bits.length,'invalid owner');
  const id=e.site;
  let before;
  if(e.idle){
   assert.equal(active,null,'idle must occur between calls');
   assert.ok(stages[id]>0,'idle helper not pending');
   assert.equal(e.who,'helper');
   before={...at(1,bits[id],stages[id]),control:'out2'};
  }else{
   assert.equal(id,cursor>>1,'contact jumps to a different component');
   if(active===null)active=at(cursor&1,bits[id],stages[id]);
   assert.equal(terminal(active.control),undefined,'first exit must be collected before another active contact');
   before=active;
  }
  assert.deepEqual(e.before,before,'prestate discontinuity');
  const {device,after,from,to}=local(before,e.who);
  const named=e.part.split(' · ')[0].replace('₀','0').replace('₁','1');
  assert.equal(named,device,'wrong leaf ownership');
  assert.deepEqual(e.room,after,'contact result mismatch');
  const route=traverse(from,to);
  assert.deepEqual(reportedRoutes,route,'reported route differs');
  const k=leaf(id,device);
  assert.equal(Math.floor(k/7),id);assert.equal(names[k%7],device);
  seen.add(k);counters[device]++;contacts++;transport+=route.length;
  hash.update(JSON.stringify([k,e.who,route,e.before,e.room])+'\n');
  if(e.idle){
   const end=stage(after);
   assert.equal(end,stages[id]-1);assert.equal(after.bit,bits[id]);
   stages[id]=end;debt--;
  }else active=after;
 },
 crossing(e){
  assert.ok(active,'missing native contacts');
  const site=cursor>>1,line=cursor&1,out=terminal(active.control),end=stage(active);
  assert.ok(out!==undefined&&active.cPhase===0&&end!==null,'not at ready boundary');
  assert.equal(out,line?2:bits[site]);assert.equal(active.bit,1-bits[site]);
  const next=native.wire[site*3+out];
  assert.deepEqual(e,{site,entrance:line?'L':'S',old:bits[site],out,next,bit:active.bit});
  debt+=end-stages[site];stages[site]=end;bits[site]=active.bit;
  baseCost+=line?12:2;crossings++;
  assert.equal(contacts+debt,baseCost,'contact/debt accounting');
  cursor=next;active=null;
  if(cursor===-2||entries.has(cursor))boundaries.push({at:crossings,cursor,bits:bits.slice(),debt});
 },
 finish(result){
  assert.equal(active,null);assert.equal(cursor,-2);assert.equal(result.cursor,cursor);
  assert.equal(result.contacts,contacts);assert.equal(result.debt,debt);
  assert.equal(result.baseCost,baseCost);assert.equal(result.events.length,crossings);
  assert.equal(stages.reduce((a,b)=>a+b,0),debt);
  assert.deepEqual(boundaries,result.boundaries,'independent instruction boundary mismatch');
  return {contacts,crossings,transport,debt,baseCost,distinctLeaves:seen.size,counters,traceSha256:hash.digest('hex')};
 }
 };
}
