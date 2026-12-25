// B01 and rail are distinct leaves. This search uses the source-observed
// alternate-block/rail grammar, not unrestricted rail-to-rail joins.
// Finite model dimensions only; collision and stack fit are not inferred.
import {b01Model} from './source-b01-fixture.mjs';
import {modelRoutePart} from './model-port-router.mjs';
import {Circuit} from '../../../src/circuit.js';
const q=.03,eps=1e-8,D=[[1,0,0],[0,0,1],[-1,0,0],[0,0,-1]],grid=p=>p.map(x=>{const n=Math.round(x/q);if(Math.abs(x-n*q)>eps)throw Error('Off model grid');return n;});
const heading=n=>{const i=D.findIndex(d=>d.every((x,j)=>Math.abs(x-n[j])<eps));if(i<0)throw Error('Noncardinal port');return i;};
const transform=([x,y,z],h)=>[D[h][0]*x+D[(h+1)%4][0]*z,y,D[h][2]*x+D[(h+1)%4][2]*z];
const recipes=[{name:'B01',kind:'block',def:b01Model()},...['straight-2','straight-4','carry-curve-left','carry-curve-right','curve-left','curve-right','ramp'].map(name=>({name,kind:'rail',def:modelRoutePart(name)}))].map(r=>({...r,delta:grid(r.def.ports.out.position),turn:heading(r.def.ports.out.normal)}));
const eq=(a,b)=>a.every((x,i)=>Math.abs(x-b[i])<eps);
export function sourcePatternRoute(from,to,{first='rail',last='rail',maxNodes=40000,bounds,allow=()=>true,id='stock-route'}={}){
 if(from.direction!=='output'||to.direction!=='input')throw Error('Wrong port directions');
 if(!['rail','block'].includes(first)||!['rail','block'].includes(last))throw Error('Wrong junction kind');
 const s=grid(from.position),t=grid(to.position),sd=heading(from.normal),td=heading(to.normal.map(x=>-x));
 bounds??=[s.map((x,i)=>Math.min(x,t[i])-12),s.map((x,i)=>Math.max(x,t[i])+12)];
 const within=p=>p.every((x,i)=>x>=bounds[0][i]&&x<=bounds[1][i]);
 const root={p:s,h:sd,next:first,prev:null},list=[root],seen=new Set(),key=n=>n.p.join(',')+'/'+n.h+'/'+n.next;
 seen.add(key(root));let g=null,visits=0;
 for(let j=0;j<list.length&&j<maxNodes;j++){
  const n=list[j];visits++;
  if(n.prev&&eq(n.p,t)&&n.h===td&&n.recipe.kind===last){g=n;break;}
  for(const r of recipes){if(r.kind!==n.next)continue;const p=n.p.map((x,i)=>x+transform(r.delta,n.h)[i]),h=(n.h+r.turn)%4,next=r.kind==='rail'?'block':'rail';
   if(!within(p)||!allow({recipe:r.name,position:n.p.map(x=>x*q),yaw:-n.h*Math.PI/2,component:r.def,prior:n}))continue;
   const m={p,h,next,prev:n,recipe:r};const k=key(m);if(!seen.has(k)){seen.add(k);list.push(m);}
  }
 }
 if(!g)return {status:'unresolved',visits,instances:[],wires:[]};
 const chain=[];for(let n=g;n.prev;n=n.prev)chain.push(n);chain.reverse();
 const instances=chain.map((n,i)=>n.recipe.def.instantiate(id+'-'+i,{position:n.prev.p.map(x=>x*q),yaw:-n.prev.h*Math.PI/2}));
 const wires=instances.slice(1).map((p,i)=>({from:{component:instances[i].id,port:'out'},to:{component:p.id,port:'in'}}));
 const circuit=new Circuit(instances,{connections:wires});
 const mate=(a,b)=>eq(a.position,b.position)&&eq(a.normal,b.normal.map(x=>-x))&&eq(a.up,b.up);
 if(!mate(from,circuit.port(instances[0].id,'in'))||!mate(circuit.port(instances.at(-1).id,'out'),to))throw Error('Endpoint mismatch');
 return {status:'source-pattern-model-route',instances,wires,visits,recipeNames:chain.map(n=>n.recipe.name),stockFitCertified:false};
}
