import {compactAdderBlueprint} from './compact-adder-blueprint.mjs';
import {m03CollectorModel,t10SpiralModel} from './m03-t10-model.mjs';
export function collectorAdderBlueprint(a,b,{width=3}={}){
 if(![2,3].includes(width)||![a,b].every(n=>Number.isInteger(n)&&n>=0&&n<2**width))throw Error("Invalid adder inputs or width");
 const g=compactAdderBlueprint(a,b),defs=new Map(),fixedEdges=[];
 for(const [id,def] of g.defs){
  if(id.startsWith('dm')||id.startsWith('im')){
   defs.set(id+'-m03',m03CollectorModel());defs.set(id+'-t10',t10SpiralModel());
  }else defs.set(id,def);
 }
 const map=(p,from)=>p.component.startsWith('dm')||p.component.startsWith('im')?{component:p.component+(from?'-t10':'-m03'),port:p.port}:p;
 const wires=g.wires.map(({from,to})=>({from:map(from,true),to:map(to,false)}));
 for(const id of ['dm0','dm1','im0','im1','im2']){
  fixedEdges.push(wires.length);wires.push({from:{component:id+'-m03',port:'out'},to:{component:id+'-t10',port:'in'}});
 }
 // The two-bit circuit is an actual subgraph of the placed three-bit design.
 // Preserve the now-unary collectors: their physical transport is reused,
 // and their unused inlet is explicitly declared unserved at the boundary.
 if(width===2){
  const removed=new Set(['b2','s3']);for(const id of removed)defs.delete(id);
  return {...g,defs,wires:wires.filter(w=>!removed.has(w.from.component)&&!removed.has(w.to.component)),halt:{component:'b1',port:'left'},fault:{component:'s2',port:'right'},unusedInputs:[{component:'dm1-m03',port:'right'},{component:'im1-m03',port:'right'}]};
 }
 return {...g,defs,wires,fixedEdges,unusedInputs:[]};
}
