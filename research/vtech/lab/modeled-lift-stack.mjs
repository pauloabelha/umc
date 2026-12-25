// A finite series of the real modeled lift instances and passive seam
// instances from the existing four-lift counter fixture. No generated shaft,
// no zero-length teleport, no stock qualification or new dynamics claim.
import {modeledCounterManifest} from './modeled-counter-manifest.mjs';
export function modeledLiftStack(n){
 if(!Number.isInteger(n)||n<1||n>4)throw Error('Available qualified model reference has 1–4 stages');
 const m=modeledCounterManifest(),ids=['lift','seam','lift2','seam2','lift3','seam3','lift4'].slice(0,2*n-1);
 const components=ids.map(id=>{const c=m.components.find(c=>c.id===id);if(!c)throw Error('Missing lift part '+id);return c;});
 const wires=ids.slice(1).map((id,i)=>{const w=m.wires.find(w=>w.from.component===ids[i]&&w.to.component===id);if(!w)throw Error('Disconnected lift chain');return w;});
 const inlet=components[0].ports.in.position,outlet=components.at(-1).ports.out.position;
 const lifts=components.filter(c=>c.elevation==='rise'),seams=components.filter(c=>c.elevation==='fall');
 const gain=lifts.reduce((a,c)=>a+c.ports.out.position[1]-c.ports.in.position[1],0);
 const loss=seams.reduce((a,c)=>a+c.ports.in.position[1]-c.ports.out.position[1],0);
 if(lifts.length!==n||Math.abs(gain-loss-(outlet[1]-inlet[1]))>1e-9||loss<0)throw Error('Lift height accounting mismatch');
 return {components,wires,n,gain,loss,rise:outlet[1]-inlet[1],inlet,outlet,stockFit:false};
}
