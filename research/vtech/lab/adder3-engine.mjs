// Certified ripple blueprint, independently executed at both L2 and L1.
// The mathematical sum is never calculated by this runtime. The result is
// decoded from the retained B switches and the actual external carry exit.
import {rippleBlueprint,encodeOperands,readOperands,carryExit} from './ripple-alu.mjs';
import {OneBarrelNet,compareCrossing,equalBits,roomStart,parked} from './one-barrel-net.mjs';
import {crossSL} from './sl-network.mjs';
export const adder3Blueprint=rippleBlueprint(3);
export class Adder3Machine{
 constructor(a=0,b=0,seed=89,policy={},blueprint=adder3Blueprint){
  this.p=blueprint;this.initial=encodeOperands(this.p,a,b);this.a=a;this.b=b;
  this.bits=this.initial.slice();this.ideal=this.initial.slice();
  this.cursor=this.p.entries[0];this.native=new OneBarrelNet(this.p.wire,this.initial,this.cursor,{seed,priority:'random',idle:'random',...policy,terminalCount:3});
  this.contacts=0;this.hops=0;this.pending=null;this.event=null;this.last=null;this.lastStates=new Map();this.visits=new Uint32Array(this.bits.length);this.trace=[];
 }
 get done(){return this.cursor<0;}
 get active(){return this.cursor>=0?this.cursor>>1:this.last?.site??0;}
 room(s){
  if(this.pending?.rooms.has(s))return this.pending.rooms.get(s);
  if(s===this.active&&!this.done)return roomStart(this.cursor&1,this.bits[s],this.pending?.stages[s]??this.native.stages[s]);
  if(this.done&&s===this.active&&this.lastStates.has(s))return this.lastStates.get(s);
  return parked(this.bits[s],this.pending?.stages[s]??this.native.stages[s]);
 }
 stepContact(){
  if(this.done)return null;
  if(!this.pending){
   const stages=this.native.stages.slice(),events=[];
   const observed=this.native.step(e=>events.push(e));
   compareCrossing(crossSL(this.p.wire,this.ideal,this.cursor),observed);
   if(!events.length)throw Error('Native crossing has no contact receipt');
   this.pending={events,observed,index:0,rooms:new Map(),stages};
   for(const e of events)if(!this.pending.rooms.has(e.site))this.pending.rooms.set(e.site,e.before);
  }
  const p=this.pending,e=p.events[p.index++];
  p.rooms.set(e.site,e.room);this.bits[e.site]=e.room.bit;this.contacts++;this.event=e;this.trace.push({type:'contact',site:e.site,part:e.part,who:e.who,idle:e.idle});
  if(p.index===p.events.length){
   if(!equalBits(this.bits,this.native.bits)||!equalBits(this.bits,this.ideal))throw Error('Retained-state disagreement');
   this.cursor=p.observed.next;this.last=p.observed;this.lastStates=p.rooms;this.visits[p.observed.site]++;this.hops++;this.trace.push({type:'wire',...p.observed});this.pending=null;
   if(this.contacts!==this.native.contacts)throw Error('Contact accounting mismatch');
   if(this.done&&this.cursor!==carryExit(0)&&this.cursor!==carryExit(1))throw Error('Fault exit, not a sum');
  }
  return e;
 }
 stepHop(){const n=this.hops;while(!this.done&&this.hops===n)this.stepContact();}
 run(){while(!this.done)this.stepContact();return this.result();}
 result(){
  if(!this.done)return null;
  const {a,b}=readOperands(this.p,this.bits),carry=Number(this.cursor===carryExit(1));
  // Decode the four observed binary digits, not the input arithmetic.
  return {a,b,carry,value:b+8*carry,contacts:this.contacts,hops:this.hops,debt:this.native.debt};
 }
}
