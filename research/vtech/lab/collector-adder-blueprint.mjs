import {compactAdderBlueprint} from './compact-adder-blueprint.mjs';
import {m03CollectorModel,t10SpiralModel} from './m03-t10-model.mjs';
export function collectorAdderBlueprint(a,b){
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
 return {...g,defs,wires,fixedEdges};
}
