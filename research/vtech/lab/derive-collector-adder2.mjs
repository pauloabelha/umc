// Pure structural restriction: retain complete transport paths, unchanged
// transforms, and exact connections. No placement created by the renderer.
import {writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import parent from './collector-source-pattern-housing-plan.json' with {type:'json'};
import {collectorAdderBlueprint} from './collector-adder-blueprint.mjs';
const key=p=>p.component+'/'+p.port;
export function deriveTwoBitPlan(){
 const g=collectorAdderBlueprint(0,0,{width:2});
 const links=new Map(parent.wires.map(w=>[key(w.from),w]));
 const keep=new Set(g.defs.keys()),wires=[];
 for(const w of g.wires){
  let p=w.from;
  for(;;){
   const next=links.get(key(p));if(!next)throw Error('Missing parent mate '+key(p));
   wires.push(next);keep.add(next.to.component);
   if(g.defs.has(next.to.component)){
    if(key(next.to)!==key(w.to))throw Error('Wrong parent destination');
    break;
   }
   p={component:next.to.component,port:'out'};
  }
 }
 const placements=parent.placements.filter(p=>keep.has(p.id));
 if(placements.length!==keep.size)throw Error('Missing parent placement');
 return {format:parent.format,placements,wires,entry:g.entry,halt:g.halt,fault:g.fault,clearanceCertified:false,stockFit:false,qualification:'Exact subset of connected three-bit model; two collector inlets unserved; stock fit, support and swept clearance open.'};
}
if(process.argv[1]===fileURLToPath(import.meta.url)){
 const plan=deriveTwoBitPlan();writeFileSync(new URL('./collector-adder2-plan.json',import.meta.url),JSON.stringify(plan,null,2)+'\n');
 console.log(JSON.stringify({parts:plan.placements.length,mates:plan.wires.length}));
}
