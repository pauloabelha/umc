// Discrete model-part route synthesis. No straight line between arbitrary
// endpoints is ever a component. Search moves are existing part RECIPES,
// and the result materializes every individual instance with matching frames.
// The source recipes are approximate models, not measured manufacturer stock.
import {straightTrack} from '../../../src/components/straight-track.js';
import {curveTrack} from '../../../src/components/curve-track.js';
import {ramp} from '../../../src/components/ramp.js';
import {ferry} from '../../../src/components/ferry.js';
import {b01Model} from './source-b01-fixture.mjs';
import {Circuit} from '../../../src/circuit.js';
const Q=.03,epsilon=1e-8;
const directions=[[1,0,0],[0,0,1],[-1,0,0],[0,0,-1]];
const yaw=d=>-d*Math.PI/2;
const transform=(p,d)=>{const [x,y,z]=p;const v=directions[d],w=directions[(d+1)%4];return [v[0]*x+w[0]*z,y,v[2]*x+w[2]*z];};
const add=(a,b)=>a.map((x,i)=>x+b[i]);
const eq=(a,b)=>a.every((v,i)=>v===b[i]);
const grid=p=>p.map(x=>{const n=Math.round(x/Q);if(Math.abs(x-n*Q)>epsilon)throw Error('Off model routing grid');return n;});
const heading=n=>{const d=directions.findIndex(v=>v.every((x,i)=>Math.abs(x-n[i])<epsilon));if(d<0)throw Error('Non-cardinal model port');return d;};
const defs=Object.freeze([
 {name:'B01',part:b01Model()},
 {name:'straight-2',part:straightTrack({length:2*Q})},
 {name:'straight-4',part:straightTrack({length:4*Q})},
 {name:'straight-6',part:straightTrack({length:6*Q})},
 {name:'curve-left',part:curveTrack({radius:4*Q,turn:-90})},
 {name:'carry-curve-left',part:curveTrack({radius:3*Q,turn:-90})},
 {name:'curve-right',part:curveTrack({radius:4*Q,turn:90})},
 {name:'carry-curve-right',part:curveTrack({radius:3*Q,turn:90})},
 {name:'ramp',part:ramp({length:6*Q,drop:2*Q})},
 {name:'lift-M09',part:ferry()},
].map(r=>Object.freeze({...r,delta:grid(r.part.ports.out.position),turn:heading(r.part.ports.out.normal)})));
export function modelRoutePart(name){
 const def=defs.find(d=>d.name===name);if(!def)throw Error('Unknown source recipe '+name);return def.part;
}
const key=(p,d,kind='')=>p.join(',')+'/'+d+'/'+kind;
const kind=n=>n==='B01'?'block':n==='lift-M09'?'lift':'rail';
const mate=(a,b)=>a==='functional'||b==='functional'||(a==='rail'&&(b==='block'||b==='lift'))||(b==='rail'&&(a==='block'||a==='lift'));
class Heap{
 a=[];
 push(x){const a=this.a;let i=a.length;a.push(x);while(i){const p=(i-1)>>1;if(a[p].f<=x.f)break;a[i]=a[p];i=p;}a[i]=x;}
 pop(){const a=this.a,r=a[0],x=a.pop();if(a.length){let i=0;while(i*2+1<a.length){let k=i*2+1;if(k+1<a.length&&a[k+1].f<a[k].f)k++;if(a[k].f>=x.f)break;a[i]=a[k];i=k;}a[i]=x;}return r;}
}
export function modelPortRoute(from,to,{id='route',maxNodes=100000,bounds=null,allow=()=>true,snapGrid=false,sourcePattern=false,firstKind='functional',lastKind='functional'}={}){
 if(from.direction!=='output'||to.direction!=='input')throw Error('Expected output and input frames');
 if(![from,to].every(p=>p.up.every((x,i)=>Math.abs(x-[0,1,0][i])<epsilon)))throw Error('Unsupported roll');
 const s=grid(from.position),t=grid(to.position),sd=heading(from.normal),td=heading(to.normal.map(x=>-x));
 // Every currently admitted recipe preserves (x+z) mod 2 and y mod 2.
 // Reject unreachable endpoints before spending a search budget. This is
 // an invariant of this model vocabulary, not a claim about stock parts.
 const mod2=x=>((x%2)+2)%2;
 const face=(p,d)=>d%2===0?mod2(p[0])===0&&mod2(p[2])===1:mod2(p[0])===1&&mod2(p[2])===0;
 if(snapGrid&&(!face(s,sd)||!face(t,td)))return {status:'unresolved',visited:0,instances:[],wires:[],reason:'Endpoint not on a model grid face'};
 if(mod2(s[0]+s[2])!==mod2(t[0]+t[2])||mod2(s[1])!==mod2(t[1]))
  return {status:'unresolved',visited:0,instances:[],wires:[],reason:'Model recipe parity invariant'};
 bounds??=[s.map((x,i)=>Math.min(x,t[i])-20),s.map((x,i)=>Math.max(x,t[i])+20)];
 const inBounds=p=>p.every((x,i)=>x>=bounds[0][i]&&x<=bounds[1][i]);
 const heuristic=p=>(Math.abs(p[0]-t[0])+Math.abs(p[1]-t[1])+Math.abs(p[2]-t[2]))/10;
 const stateKey=(p,d,k)=>key(p,d,sourcePattern?k:'');
 const root={p:s,d:sd,g:0,f:heuristic(s),prev:null,kind:firstKind},heap=new Heap(),best=new Map([[stateKey(s,sd,firstKind),0]]);heap.push(root);
 let goal=null,visited=0;
 while(heap.a.length&&visited<maxNodes){
  const cur=heap.pop();if(cur.g!==best.get(stateKey(cur.p,cur.d,cur.kind)))continue;visited++;
  if(eq(cur.p,t)&&cur.d===td&&(!sourcePattern||mate(cur.kind,lastKind))){goal=cur;break;}
  for(const def of defs){
   if(!sourcePattern&&def.name==='B01')continue;
   const nextKind=kind(def.name);if(sourcePattern&&!mate(cur.kind,nextKind))continue;
   if(sourcePattern&&def.name==='straight-6')continue;
   const p=add(cur.p,transform(def.delta,cur.d)),d=(cur.d+def.turn)%4,g=cur.g+1;
   const k=stateKey(p,d,nextKind);if(!inBounds(p)||(snapGrid&&!face(p,d))||g>=(best.get(k)??Infinity))continue;
   // A caller may reject moves using actual geometry/reserved volumes. The
   // default only establishes port-frame routing, NOT collision clearance.
   if(!allow({recipe:def.name,component:def.part,position:cur.p.map(x=>x*Q),yaw:yaw(cur.d),end:p.map(x=>x*Q),prior:cur}))continue;
   const n={p,d,g,f:g+heuristic(p),prev:cur,def,kind:nextKind};best.set(k,g);heap.push(n);
  }
 }
 if(!goal)return {status:'unresolved',visited,instances:[],wires:[],reason:'No bounded exact model-part route found'};
 const chain=[];for(let n=goal;n.prev;n=n.prev)chain.push(n);chain.reverse();
 const instances=chain.map((n,i)=>n.def.part.instantiate(id+'-'+i,{position:n.prev.p.map(x=>x*Q),yaw:yaw(n.prev.d)}));
 const wires=instances.slice(1).map((p,i)=>({from:{component:instances[i].id,port:'out'},to:{component:p.id,port:'in'}}));
 const circuit=new Circuit(instances,{connections:wires});
 const match=(a,b)=>a.position.every((x,i)=>Math.abs(x-b.position[i])<epsilon)&&a.normal.every((x,i)=>Math.abs(x+b.normal[i])<epsilon);
 if(instances.length&&(!match(from,circuit.port(instances[0].id,'in'))||!match(circuit.port(instances.at(-1).id,'out'),to)))throw Error('Route endpoint mismatch');
 return {status:'port-mated-model-route',visited,instances,wires,recipes:chain.map(n=>n.def.name),stockFit:false,clearanceCertified:false};
}
