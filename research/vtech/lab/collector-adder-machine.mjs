// Instantiate the exact persisted placement, never regenerate a layout per
// input. All arithmetic executes as actual Component visits including each
// named straight, curve, ramp, M09 lift, M03 bowl and T10 spiral.
import {Circuit} from '../../../src/circuit.js';
import {straightTrack} from '../../../src/components/straight-track.js';
import {BoundAssembly} from './bound-assembly.mjs';
import {collectorAdderBlueprint} from './collector-adder-blueprint.mjs';
import {modelRoutePart} from './model-port-router.mjs';
import placement from './collector-adder-plan.json' with {type:'json'};
const key=p=>p.component+'/'+p.port;
export function makeCollectorAdder(a,b,{plan=placement,width=3}={}){
 if(plan.format!=='umc-placed-model-candidate-v1')throw Error('Unrecognized plan format');
 const graph=collectorAdderBlueprint(a,b,{width});
 const ids=new Set(),core=new Set(),passThrough=new Set(),instances=plan.placements.map(p=>{
  if(ids.has(p.id))throw Error('Duplicate placement '+p.id);
  ids.add(p.id);let def;
  switch(p.recipe?.kind){
   case 'core':if(p.recipe.name!==p.id||!graph.defs.has(p.id))throw Error('Unknown functional part '+p.id);
    core.add(p.id);def=graph.defs.get(p.id);break;
   case 'stub':if(!Number.isInteger(p.recipe.cells)||p.recipe.cells<=0)throw Error('Invalid stock-inspired model stub');
    def=straightTrack({length:p.recipe.cells*.03});passThrough.add(p.id);break;
   case 'route':def=modelRoutePart(p.recipe.name);passThrough.add(p.id);break;
   default:throw Error('Unknown part recipe '+p.id);
  }
  return def.instantiate(p.id,{position:p.position,yaw:p.yaw});
 });
 if(core.size!==graph.defs.size)throw Error('Missing functional part');
 const links=new Map();for(const w of plan.wires){if(links.has(key(w.from)))throw Error('Duplicate wire');links.set(key(w.from),w.to);}
 const visitedRoutes=new Set(),visitedLinks=new Set();
 // Contract ONLY known transport leaves. Every source-to-target chain must
 // match the exact functional graph, and every physical leaf must belong to
 // a chain. This rejects omitted, rewired or disconnected tracks.
 for(const w of graph.wires){
  let p=w.from;
  for(;;){
   const k=key(p),target=links.get(k);
   if(!target||visitedLinks.has(k))throw Error('Missing, reused or cyclic transport at '+k);
   visitedLinks.add(k);
   if(core.has(target.component)){
    if(key(target)!==key(w.to))throw Error('Wrong functional destination '+key(target));
    break;
   }
   if(!passThrough.has(target.component)||target.port!=='in'||visitedRoutes.has(target.component))throw Error('Invalid transport '+key(target));
   visitedRoutes.add(target.component);p={component:target.component,port:'out'};
  }
 }
 if(visitedRoutes.size!==passThrough.size||visitedLinks.size!==plan.wires.length)throw Error('Unaccounted assembly parts or wires');
 if(key(plan.entry)!==key(graph.entry)||key(plan.halt)!==key(graph.halt)||key(plan.fault)!==key(graph.fault))throw Error('Boundary contract mismatch');
 const circuit=new Circuit(instances,{connections:plan.wires});
 const assembly=new BoundAssembly(circuit,{entry:graph.entry,externalInputs:graph.unusedInputs,externalOutputs:[graph.halt,graph.fault]});
 return {assembly,plan,width,halt:graph.halt,fault:graph.fault};
}
export function collectorAdderResult(machine,event){
 if(!event?.halted||event.component!==machine.halt.component||event.output!==machine.halt.port)return null;
 return Array.from({length:machine.width+1},(_,i)=>i).reduce((n,i)=>n+(machine.assembly.stateOf('s'+i)==='right'?1<<i:0),0);
}
