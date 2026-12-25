// Observational projection of the frozen Marbly-8 netlist. Neither the
// floorplan nor the UI participates in control flow, arithmetic or state.
import {makeMarbly8,assembleMarbly8,loadProgram,inspect} from './marbly8.mjs';
import {appendMarbly8RAM} from './append-ram.mjs';
import {crossSL} from './sl-network.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from './one-barrel-net.mjs';

export const proofCommit='c751a9b34fa535dce3db650bf7333e9c00191484';
export const runtimeCommit='bd75b08af2a72849e4d1342ca9477c4582770640';
export const palette=['#568e87','#8d9eb4','#cf9c5d','#7d96bc','#b2a2c9','#a7b4a1'];
export const regions=['ALU & A/B','C/D registers','RAM','ROM','Caller banks','RAM callers'];
const region=s=>s<2912?0:s<3168?1:s<10976?2:s<15904?3:s<36416?4:5;

// An injective, integer, logical floorplan. This is NOT physical placement
// or gravity routing: each cube is a single S/L switch, not a plastic part.
export function floorplan(cpu){
 const width=64,depth=32,plane=width*depth;
 const cells=new Int16Array(cpu.sites*3),kind=new Uint8Array(cpu.sites);
 for(let s=0;s<cpu.sites;s++){
  cells[3*s]=s%width;cells[3*s+1]=Math.floor(s/plane);
  cells[3*s+2]=Math.floor(s/width)%depth;kind[s]=region(s);
 }
 return {cells,kind,width,depth,height:Math.ceil(cpu.sites/plane),
  cellToSite(x,y,z){if(![x,y,z].every(Number.isInteger)||x<0||x>=width||z<0||z>=depth||y<0)return -1;const s=y*plane+z*width+x;return s<cpu.sites?s:-1;},
  // Top view logically unfolds the stacked tiers without hiding a switch.
  top(s){return [s%width,Math.floor(s/width)];}
 };
}
export class CrystalMachine {
 constructor(reg,source,seed=89){this.seed=seed;this.cpu=makeMarbly8(reg,{appendRAM:appendMarbly8RAM});this.program=assembleMarbly8(source);this.layout=floorplan(this.cpu);this.reset();}
 reset(){this.bits=loadProgram(this.cpu,this.program);this.cursor=this.cpu.entries[0];this.native=new OneBarrelNet(this.cpu.wire,this.bits,this.cursor,{seed:this.seed,priority:'random',idle:'random'});this.hops=0;this.instructions=0;this.last=null;this.roomEvents=[];this.hits=new Uint32Array(this.cpu.sites);this.boundary=true;this.lastBoundary=this.native.snapshot();this.startPC=0;this.lastCompleted=null;}
 read(){return {...inspect(this.cpu,this.bits,this.cursor),mem:this.cpu.ram.memoryBitSites.map(word=>word.reduce((v,base,i)=>v+this.bits[base]*2**i,0)),boundary:this.boundary};}
 step(){
  if(this.cursor<0)return null;
  const events=[],e=crossSL(this.cpu.wire,this.bits,this.cursor);
  const q=this.native.step(x=>events.push(x));compareCrossing(e,q);
  if(this.native.bits[e.site]!==this.bits[e.site])throw Error('Physical model projection mismatch');
  this.cursor=e.next;this.hops++;this.hits[e.site]++;this.last=e;this.roomEvents=events;
  this.boundary=this.cursor<0||this.cpu.entries.includes(this.cursor);
  if(this.boundary){
   if(!equalBits(this.native.bits,this.bits)||this.native.cursor!==this.cursor)throw Error('Full retained state mismatch');
   this.instructions++;this.lastCompleted={from:this.lastBoundary,to:this.native.snapshot(),pc:this.startPC};
   this.lastBoundary=this.lastCompleted.to;this.startPC=this.cpu.entries.indexOf(this.cursor);
  }
  return e;
 }
 // Recompute the previous completed instruction under an independently
 // chosen schedule. The original retained bits and residual debt are used.
 zoom(seed=93){
  if(!this.lastCompleted)return null;
  const {from,to,pc}=this.lastCompleted;
  const native=OneBarrelNet.restore(this.cpu.wire,from,{seed,priority:'random',idle:'random'});
  const bits=from.bits.slice();let cursor=from.cursor,n=0;
  do{if(++n>2000000)throw Error('Missing instruction boundary');const e=crossSL(this.cpu.wire,bits,cursor),q=native.step();compareCrossing(e,q);cursor=e.next;}
  while(cursor>=0&&!this.cpu.entries.includes(cursor));
  if(cursor!==to.cursor||!equalBits(bits,to.bits)||!equalBits(native.bits,to.bits))throw Error('Zoom mismatch');
  if(native.contacts-from.contacts+native.debt!==native.baseCost-from.baseCost+from.debt)throw Error('Contact potential mismatch');
  return {pc,crossings:n,contacts:native.contacts-from.contacts,startDebt:from.debt,endDebt:native.debt};
 }
}
