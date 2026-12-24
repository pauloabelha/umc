// An explicit in-place ripple adder over the ideal shared-toggle S/L basis.
// No runtime op, read, carry calculation, or hidden memory mutation is needed:
// the only execution step is crossSL on the returned fixed graph.
import {Builder,crossSL} from './sl-network.mjs';
export const carryExit = c => c ? -3 : -2;
const bitOf=(word,i)=>Math.floor(word/2**i)%2;

// As in makeCPU: a paired retained bit, and twin one-hot return banks.
// Enter through caller j, mark both banks, traverse the shared data pair,
// scan the old-bit bank, clear marker twin, and restore the data by using
// a caller/result-specific blind entry. All auxiliary markers, including
// the entry duplicators, return to their initial orientation.
function sharedRead(g,name,count){
 const [main,blind]=g.pair(name+'.storage',0);
 const restores=[blind];
 while(restores.length<2*count)restores.push(...g.duplicate(name+'.restore',restores.shift()));
 const bank=[0,1].map(v=>Array.from({length:count},(_,j)=>{
  const [scan,base]=g.pair(name+'.caller'+j+'.bank'+v,0), ports=[base];
  while(ports.length<3)ports.push(...g.duplicate(name+'.marker',ports.shift()));
  return {scan,set:ports[0],restore:ports[1],clear:ports[2]};
 }));
 for(let j=0;j<count;j++){g.link(bank[0][j].set,bank[1][j].set.input);g.link(bank[1][j].set,main.input);}
 for(const v of [0,1]){
  g.connect(main.outputs[v],bank[v][0].scan.input);
  for(let j=0;j<count;j++){
   const m=bank[v][j],r=restores[2*j+v];
   g.connect(m.scan.outputs[0],m.restore.input);g.link(m.restore,j+1<count?bank[v][j+1].scan.input:-4);
   g.connect(m.scan.outputs[1],bank[1-v][j].clear.input);
   g.link(bank[1-v][j].clear,r.input);
  }
 }
 return {site:main.outputs[0][0],inputs:bank[0].map(m=>m.set.input),outputs:bank[0].map((_,j)=>[restores[2*j],restores[2*j+1]])};
}

// One complete 1-bit cell. A is nondestructively read via the actual two
// carry-in mouths of a shared pair. If a=cin, B stays unchanged and the
// outgoing carry is a. Otherwise B toggles and its old value chooses carry.
function addCell(g,name,carryOut){
 const begin=g.bits.length;
 const a=sharedRead(g,name+'.A',2);
 const [b,unused]=g.pair(name+'.B.storage',0);
 g.link(unused,-4); // unavailable alternate entry has explicit failure exits
 for(const v of [0,1])g.connect(b.outputs[v],carryOut[v]);
 for(const c of [0,1])for(const x of [0,1])g.link(a.outputs[c][x],c===x?carryOut[x]:b.input);
 return {begin,end:g.bits.length,inputs:a.inputs,sites:{a:a.site,b:b.outputs[0][0]}};
}

export function rippleBlueprint(width){
 if(!Number.isInteger(width)||width<1||width>24)throw Error('Width out of range [1,24]');
 const g=new Builder(),cells=new Array(width);
 let carryOut=[carryExit(0),carryExit(1)];
 // Physically disjoint leaf IDs. Carry outlets are literal next-cell inlets.
 for(let i=width-1;i>=0;i--){cells[i]=addCell(g,'digit'+i,carryOut);carryOut=cells[i].inputs;}
 if(g.wires.some(r=>r.some(x=>!Number.isInteger(x)||x===-1)))throw Error('Incomplete wiring');
 return {width,entries:carryOut,cells,initial:Uint8Array.from(g.bits),wire:Int32Array.from(g.wires.flat()),names:g.names};
}
export function encodeOperands(p,a,b){
 if(!Number.isInteger(a)||a<0||a>=2**p.width||!Number.isInteger(b)||b<0||b>=2**p.width)throw Error('Operand out of range');
 const s=p.initial.slice();
 for(const [i,c] of p.cells.entries()){
  for(const [r,w] of [[c.sites.a,a],[c.sites.b,b]])s[r]=s[r+1]=bitOf(w,i);
 }
 return s;
}
export function readOperands(p,bits){
 let a=0,b=0;
 for(const [i,c] of p.cells.entries()){
  for(const r of [c.sites.a,c.sites.b])if(bits[r]!==bits[r+1])throw Error('Non-quiescent retained pair');
  a+=2**i*bits[c.sites.a];b+=2**i*bits[c.sites.b];
 }
 return {a,b};
}
export function traverse(p,bits,entry,limit=100000){
 let cursor=entry,n=0;const trace=[];
 do{
  if(++n>limit)throw Error('No first exit within bound');
  if(cursor<0||cursor>=bits.length*2)throw Error('No valid control token');
  const e=crossSL(p.wire,bits,cursor);trace.push(e);cursor=e.next;
 }while(cursor>=0);
 if(cursor!==carryExit(0)&&cursor!==carryExit(1))throw Error('Unexpected failure exit '+cursor);
 return {cursor,carry:cursor===carryExit(1)?1:0,bits,trace,crossings:n};
}
