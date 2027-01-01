// Discrete geometry screening after height optimization; no dynamics.
import {buildRF} from '../rf-physics/board.mjs';
import {screen} from '../connected/geometry.mjs';
import {clearance} from '../loop/clearance.mjs';
for(const branchLead of [.35,.49,.75,1,1.25])for(const blindLead of [.35,.55,.75,1,1.22]){
 const opts={yOffset:-.37,joinHeight:-.55,branchLead,blindLead};let r;
 try{
  r=await buildRF(0,opts);const parts=r.links.flatMap(l=>l.exp.parts),connections=r.links.flatMap(l=>l.exp.connections);
  const hits=clearance({bodies:r.links.flatMap(l=>l.exp.bodies),connections});
  const geom=await screen(0,opts,buildRF);
  console.log(JSON.stringify({opts,parts:parts.length,lifts:parts.filter(p=>p.kind==='FerryElevator').length,designHits:hits.length,hits:geom.hits.filter(h=>!h.adjacent).length,examples:geom.hits.filter(h=>!h.adjacent).slice(0,2)}));
 }catch(e){console.log(JSON.stringify({opts,error:e.message}));}finally{r?.dispose()}
}
