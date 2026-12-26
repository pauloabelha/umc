// Conditional discrete event semantics, transcribed from MarbleRelay.OneBarrel
// (OneBarrel.lean, OneBarrelNetwork.lean). No physical trajectory is asserted.
// A lever stores its *next* arm (complement of physical last orientation).
export const Place=Object.freeze({B:'barrel',X:'sorter',P:'phase',D:'mouth',A0:'arm0',A1:'arm1',O0:'out0',O1:'out1',O2:'out2'});
export const Stage=Object.freeze({waiting:0,sorting:2,resetting:1}); // value = owed contacts
const {B,X,P,D,A0,A1,O0,O1,O2}=Place;
const out=p=>p===O0?0:p===O1?1:p===O2?2:null;
const flip=b=>1-b;
function assert(ok,reason){if(!ok)throw Error(reason);}
function bit(b){return b===0||b===1;}
function stage(r){return r===0||r===1||r===2;}
export function roomStart(line,b,r){
 if(!bit(line)||!bit(b)||!stage(r))throw Error('Illegal room boundary');
 return {control:line?B:D,helper:r===0?B:r===1?P:X,bit:b,cPhase:0,hPhase:r===0?0:1};
}
function data(s,who){
 const right=s.bit;
 return {...s,[who]:right?A1:A0,bit:flip(right)};
}
function cMove(s){
 switch(s.control){
  case X:return {...s,control:P};
  case P:return {...s,control:s.cPhase?O2:B,cPhase:flip(s.cPhase)};
  case D:return data(s,'control');
  case A0:return {...s,control:O0};
  case A1:return {...s,control:O1};
  default:return null;
 }
}
function hMove(s){
 switch(s.helper){
  case X:return {...s,helper:P};
  case P:return {...s,helper:s.hPhase?B:D,hPhase:flip(s.hPhase)};
  case D:return data(s,'helper');
  case A0:case A1:return {...s,helper:B};
  default:return null;
 }
}
const contact=(who,p)=>{
 switch(p){
  case X:return 'X · material sorter';
  case P:return who==='helper'?'H · helper phase lever':'C · control phase lever';
  case D:return 'D · data lever';
  case A0:return 'S₀ · left arm sorter';
  case A1:return 'S₁ · right arm sorter';
  default:return 'B · tipping barrel';
 }
};
// Lean tick chooses either enabled visitor, with fallback to the other.
// A full barrel has priority and releases both visitors in a single event.
export function roomTick(s,helperFirst){
 if(s.control===B&&s.helper===B)return {room:{...s,control:X,helper:X},who:'both',part:contact('both',B)};
 const first=helperFirst?'helper':'control',second=helperFirst?'control':'helper';
 const move=who=>who==='helper'?hMove(s):cMove(s);
 const a=move(first),b=a??move(second);
 if(!b)return null;
 const who=a?first:second;
 return {room:b,who,part:contact(who,s[who])};
}
// Exact first-exit boundary invariant; no silently settled helper.
export function roomCollect(s){
 const channel=out(s.control);
 if(channel===null||s.cPhase!==0)return null;
 let stage=null;
 if(s.helper===B&&s.hPhase===0)stage=0;
 if(s.helper===X&&s.hPhase===1)stage=2;
 if(s.helper===P&&s.hPhase===1)stage=1;
 return stage===null?null:{channel,bit:s.bit,stage};
}
export function parked(b,r){return {...roomStart(1,b,r),control:O2};}
export function randomOrder(seed){
 let state=(seed>>>0)||1;
 return ()=>{state^=state<<13;state^=state>>>17;state^=state<<5;return (state>>>0)/4294967296;};
}
function equalBits(a,b){
 if(a.length!==b.length)return false;
 for(let i=0;i<a.length;i++)if(a[i]!==b[i])return false;
 return true;
}
export {equalBits};
function validTerminalCount(n){return Number.isSafeInteger(n)&&n>=1&&n<=Number.MAX_SAFE_INTEGER-1;}
function validDestination(d,bits,terminalCount){
 return Number.isSafeInteger(d)&&(d>=0?d<2*bits:d<=-2&&d>=-1-terminalCount);
}
function validateTerminals(wire,bits,terminalCount){
 assert(validTerminalCount(terminalCount),'Invalid terminal count');
 // Every connection is validated once upon construction/import, including
 // currently unreachable leaves. The legacy two-terminal default is unchanged.
 assert(wire.length===bits*3,'Wrong network wire count');
 assert(wire.every(d=>validDestination(d,bits,terminalCount)),'Unconnected room exit or invalid terminal');
}
export function roomTravel(line,b,r,choose,record){
 let s=roomStart(line,b,r),n=0;
 while(out(s.control)===null){
  if(n===14)throw Error('Room missed first exit within certified 14-contact bound');
  const e=roomTick(s,choose());if(!e)throw Error('No enabled room contact');
  // Detach observed snapshots from the next live microstate.
  if(record)record({...e,room:{...e.room},before:{...s}});
  s=e.room;n++;
 }
 const p=roomCollect(s);
 assert(p!==null,'First exit violates six-state return invariant');
 // The monitor is an assertion, not a routing rule.
 assert(n+p.stage===(line?12:2)+r,'Room contact potential mismatch');
 return {...p,n};
}

// Own state and own token, never assigned an ideal crossing result. A snapshot
// encodes every inactive room in its exact six-state (bit, pending stage)
// representation. Inactive returns commute with active calls; inter-call delay
// steps implement OneBarrelNetwork.rest as actual sorter/phase contacts.
export class OneBarrelNet {
 constructor(wire,initial,cursor,{seed=7,priority='random',idle='random',terminalCount=2}={}){
  validateTerminals(wire,initial.length,terminalCount);
  assert(Number.isInteger(cursor)&&cursor>=0&&cursor<initial.length*2,'Invalid entry');
  assert(['random','control','helper'].includes(priority),'Unknown local priority');
  assert(['random','hold','drain'].includes(idle),'Unknown inter-call delay');
  this.wire=wire;this.bits=initial.slice();this.stages=new Uint8Array(initial.length);
  this.pending=new Set();this.cursor=cursor;this.terminalCount=terminalCount;
  this.contacts=0;this.calls=0;this.baseCost=0;this.debt=0;
  this.idleContacts=0;this.activeContacts=0;
  this.configure(seed,priority,idle);
 }
 configure(seed,priority,idle){assert(['random','control','helper'].includes(priority),'Unknown local priority');assert(['random','hold','drain'].includes(idle),'Unknown inter-call delay');this.random=randomOrder(seed);this.priority=priority;this.idle=idle;}
 snapshot(){return {bits:this.bits.slice(),stages:this.stages.slice(),pending:[...this.pending],cursor:this.cursor,terminalCount:this.terminalCount,contacts:this.contacts,calls:this.calls,baseCost:this.baseCost,debt:this.debt,idleContacts:this.idleContacts,activeContacts:this.activeContacts};}
 // Exact reconstruction of a boundary. No stage is discarded or chosen.
 static restore(wire,s,{seed=7,priority='random',idle='random',terminalCount=2}={}){
  assert((s.terminalCount??2)===terminalCount,'Checkpoint terminal count mismatch');
  validateTerminals(wire,s.bits.length,terminalCount);
  assert(validDestination(s.cursor,s.bits.length,terminalCount),'Checkpoint token address invalid');
  const x=Object.create(OneBarrelNet.prototype);
  x.wire=wire;Object.assign(x,{...s,bits:s.bits.slice(),stages:s.stages.slice(),pending:new Set(s.pending),terminalCount});
  assert(x.bits.length*3===wire.length&&x.stages.length===x.bits.length,'Malformed checkpoint dimensions');
  let owed=0;for(let i=0;i<x.bits.length;i++){
   assert(bit(x.bits[i])&&stage(x.stages[i]),'Malformed retained room state');
   assert(x.pending.has(i)===(x.stages[i]!==0),'Malformed pending-helper index');owed+=x.stages[i];
  }
  assert([...x.pending].every(i=>Number.isInteger(i)&&i>=0&&i<x.bits.length),'Malformed pending-helper site');
  assert(x.pending.size===s.pending.length&&owed===x.debt,'Malformed helper debt');
  for(const key of ['calls','contacts','baseCost','debt','idleContacts','activeContacts'])assert(Number.isSafeInteger(x[key])&&x[key]>=0,'Malformed checkpoint counter');
  assert(x.contacts===x.idleContacts+x.activeContacts,'Malformed contact count');
  x.balance();
  x.configure(seed,priority,idle);return x;
 }
 // External controls match the existing game interface exactly. They are not
 // a physical launch/recharge claim, and are not used on internal transitions.
 externalBit(site,b){assert(this.calls===0||this.cursor===-2,'External input requires initial or HALT boundary');assert(Number.isInteger(site)&&site>=0&&site<this.bits.length&&bit(b),'Invalid input latch');this.bits[site]=b;}
 externalLaunch(cursor){assert(this.cursor>=0&&this.calls===0||this.cursor===-2,'Launch requires initial or HALT boundary');assert(Number.isInteger(cursor)&&cursor>=0&&cursor<this.bits.length*2,'Invalid external entry');this.cursor=cursor;}
 setStage(site,r){assert(stage(r),'Invalid helper stage');this.debt+=r-this.stages[site];this.stages[site]=r;if(r)this.pending.add(site);else this.pending.delete(site);}
 balance(){assert(this.contacts+this.debt===this.baseCost,'Global contact potential mismatch');}
 idleOne(site,record){
  const r=this.stages[site];assert(r>0,'Cannot return a waiting helper');
  const s=parked(this.bits[site],r),t=hMove(s),p=roomCollect(t);
  assert(p&&p.bit===s.bit&&p.stage===r-1,'Invalid inactive helper contact');
  this.setStage(site,p.stage);this.contacts++;this.idleContacts++;
  if(record)record({site,who:'helper',part:contact('helper',s.helper),before:s,room:t,idle:true});
 }
 idleReturns(record){
  if(this.idle==='hold')return;
  let n=this.idle==='drain'?this.debt:Math.floor(this.random()*3);
  while(n--&&this.pending.size){
   let index=this.idle==='drain'?0:Math.floor(this.random()*this.pending.size);
   let site;for(const s of this.pending){if(index--===0){site=s;break;}}
   this.idleOne(site,record);
  }
 }
 step(record){
  if(this.cursor<0)return null;
  assert(this.cursor<this.bits.length*2,'Token outside room network');
  this.idleReturns(record);
  const site=this.cursor>>1,line=this.cursor&1,b=this.bits[site],r=this.stages[site];
  const chooser=()=>this.priority==='helper'||(this.priority==='random'&&this.random()<.5);
  const p=roomTravel(line,b,r,chooser,record?e=>record({...e,site,idle:false}):undefined);
  // Select actual observed output *before* any ideal comparison.
  const next=this.wire[site*3+p.channel];
  assert(validDestination(next,this.bits.length,this.terminalCount),'Unconnected room exit');
  this.bits[site]=p.bit;this.setStage(site,p.stage);
  this.cursor=next;this.contacts+=p.n;this.activeContacts+=p.n;this.baseCost+=line?12:2;this.calls++;
  this.balance();
  return {site,entrance:line?'L':'S',old:b,out:p.channel,next,bit:p.bit};
 }
}
export function compareCrossing(ideal,lower){
 for(const k of ['site','entrance','old','out','next','bit'])assert(ideal?.[k]===lower?.[k],`Crossing disagreement: ${k} (ideal ${ideal?.[k]}, room ${lower?.[k]})`);
}
