// The native evaluator remains authoritative. For slow motion, a completed
// call's *actual* recorded events are exposed one at a time. The presentation
// clock is deliberately behind the evaluator until the last contact. No state
// is guessed or reset, and the displayed control/data are actual snapshots.
import {parked,roomStart} from './one-barrel-net.mjs';
import {inspect} from './marbly8.mjs';
export class ContactPlayer {
 constructor(machine){this.m=machine;this.pending=null;}
 get inFlight(){return this.pending!==null;}
 get contact(){return this.pending?.current??null;}
 get shownHops(){return this.pending?.hops??this.m.hops;}
 get shownInstructions(){return this.pending?.instructions??this.m.instructions;}
 get shownContacts(){return this.pending?this.pending.contacts+this.pending.index:this.m.native.contacts;}
 get shownCursor(){return this.pending?.cursor??this.m.cursor;}
 get shownDebt(){return this.pending?.debt??this.m.native.debt;}
 get shownPC(){return this.pending?.pc??this.m.startPC;}
 get shownBits(){return this.pending?.bits??this.m.bits;}
 room(s){
  if(this.pending?.rooms.has(s))return this.pending.rooms.get(s);
  if(s===(this.shownCursor>>1)&&this.shownCursor>=0)return roomStart(this.shownCursor&1,this.m.native.bits[s],this.m.native.stages[s]);
  return parked(this.m.native.bits[s],this.m.native.stages[s]);
 }
 controlRoom(){return this.shownCursor>=0?this.shownCursor>>1:this.m.last?.site??0;}
 read(){
  if(!this.pending)return this.m.read();
  const m=this.m,b=this.shownBits,o=inspect(m.cpu,b,this.shownCursor);
  return {...o,mem:m.cpu.ram.memoryBitSites.map(word=>word.reduce((v,base,i)=>v+b[base]*2**i,0)),boundary:false};
 }
 step(){
  if(!this.pending){
   if(this.m.cursor<0)return null;
   const m=this.m,p={previous:m.last,cursor:m.cursor,pc:m.startPC,hops:m.hops,instructions:m.instructions,contacts:m.native.contacts,debt:m.native.debt,bits:m.bits.slice(),rooms:new Map(),index:0,current:null};
   m.step();p.events=m.roomEvents;
   if(!p.events.length)throw Error('Native call has no recorded contact');
   for(const e of p.events)if(!p.rooms.has(e.site))p.rooms.set(e.site,e.before);
   this.pending=p;
  }
  const p=this.pending,e=p.events[p.index++];
  p.current=e;p.rooms.set(e.site,e.room);p.bits[e.site]=e.room.bit;
  if(p.index===p.events.length){
   // The final event equals the existing evaluator's checked endpoint.
   for(const [s] of p.rooms)if(p.bits[s]!==this.m.bits[s])throw Error('Projected contact endpoint mismatch');
   this.pending=null;
  }
  return {event:e,completed:!this.pending};
 }
 reset(){this.pending=null;}
}
