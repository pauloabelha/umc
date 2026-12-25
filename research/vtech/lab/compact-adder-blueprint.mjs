// Alternate small adder: repeated physical decrement + increment.
// This is an independently executable COMPONENT GRAPH, not a fitted layout.
// Only after actual transport routing succeeds may it enter BoundAssembly.
import {tGate} from '../../../src/components/t-gate.js';
import {mergeTrack} from '../../../src/components/merge-track.js';
export function compactAdderBlueprint(a,b,{receiver=()=>mergeTrack({outputOffset:.03})}={}){
 if(![a,b].every(n=>Number.isInteger(n)&&n>=0&&n<=7))throw Error('3-bit inputs required');
 const defs=new Map(),wires=[],entry={component:'b0',port:'in'};
 const end=(component,port)=>({component,port}),wire=(from,to)=>wires.push({from,to});
 const bank=(prefix,n,value,carry,done)=>{
  const exits=[];
  for(let i=0;i<n;i++){
   const id=prefix+i;
   defs.set(id,tGate({initialState:value&(1<<i)?'right':'left'}));
   exits.push(end(id,done));
   if(i+1<n)wire(end(id,carry),end(prefix+(i+1),'in'));
  }
  return {exits,overflow:end(prefix+(n-1),carry)};
 };
 // DEC: old 0 takes borrow, flips to 1; old 1 completes and flips to 0.
 const dec=bank('b',3,b,'left','right');
 // INC: old 1 takes carry, flips to 0; old 0 completes and flips to 1.
 const inc=bank('s',4,a,'right','left');
 const merge=(sources,prefix,target)=>{
  let q=sources.slice(),i=0;
  while(q.length>1){
   const next=[];
   for(let j=0;j<q.length;j+=2){
    if(j+1===q.length){next.push(q[j]);continue;}
    const id=prefix+i++;
    defs.set(id,receiver());
    wire(q[j],end(id,'left'));wire(q[j+1],end(id,'right'));next.push(end(id,'out'));
   }
   q=next;
  }
  wire(q[0],target);
 };
 merge(dec.exits,'dm',end('s0','in'));
 merge(inc.exits,'im',entry);
 // B underflow is normal stop. S overflow is distinct error exit and
 // unreachable on legal 3-bit A,B. B consumed/restores to 7 at halt.
 return {defs,wires,entry,halt:dec.overflow,fault:inc.overflow};
}
