import {rfDecjz} from '../../booklet/library/rf-bit.mjs';
import {initPhysics} from '../../m56/physics.mjs';
import {createWorld} from '../../booklet/shared-physics/components.mjs';
import {mountedSurfaces,sourceOverhang} from '../rf-guard-forward-2027-01-02/surface.mjs';
import {clearance} from '../../booklet/loop/clearance.mjs';
import {feedbackRoute,forwardRoute,mergeApproaches} from '../../booklet/returns/guard-routes.mjs';
const p=rfDecjz('0000');await initPhysics();const w=createWorld();
try{
 const a=await p.children[0].mountInto(w,{origin:[0,0,0]});
 const b=await p.children[1].mountInto(w,{origin:[8,-.30,0]});
 const mounted=mountedSurfaces(w,[a,b]);
 const relief=(f,l)=>sourceOverhang(mounted,f,l).overhang+.00001;
 const prior=[forwardRoute(a.frames.R0,b.frames.READ,{lead:.30,radius:.135,relief:relief(a.frames.R0,'A/Y/S0/far'),firstDrop:.025,lastDrop:.025}),feedbackRoute(b.frames.R1,b.frames.FLIP,{lead:1.2,west:.30,relief:relief(b.frames.R1,'B/Y/S1/far')}).c];
 const base=[...mounted,...prior.flatMap(r=>r.bodies())];
 const connections=prior.flatMap(r=>r.connections);
 const results=[];
 const frames={a:a.frames,b:b.frames};
 const sourceRelief=relief(a.frames.R1,'A/Y/S1/far');
 for(const z of [2.4,3.0,3.6])for(const y of [-.95,-1.15,-1.35])for(const aLead of [.25,.35,.45])for(const bLead of [.35,.5,.65]){
  const {m,ar,br}=mergeApproaches(a.frames.R1,b.frames.Done,{z,y,aLead,bLead,relief:relief(a.frames.R1,'A/Y/S1/far')});
  const hits=clearance({bodies:[...base,...m.bodies(),...ar.bodies(),...br.bodies()],connections:[...connections,...ar.connections,...br.connections]});
  results.push({z,y,aLead,bLead,hits});
 }
 const feedback=[];
 const params={z:2.4,y:-.95,aLead:.35,bLead:.5};
 const {m,ar,br}=mergeApproaches(a.frames.R1,b.frames.Done,{...params,relief:relief(a.frames.R1,'A/Y/S1/far')});
 const from=m.port('M','out'),to=a.frames.FLIP;
 for(const count of [9,10])for(const lead of [.30,.60,.90,1.2])for(const west of [.30,.60,.90]){
   const {c,drop}=feedbackRoute(from,to,{count,lead,west,id:'M-return'});
   const hits=clearance({bodies:[...base,...m.bodies(),...ar.bodies(),...br.bodies(),...c.bodies()],connections:[...connections,...ar.connections,...br.connections,...c.connections]});
   feedback.push({count,lead,west,drop,hits});
 }
 console.log(JSON.stringify({frames,sourceRelief,results,params,from,to,feedback},null,2));
}finally{w.free()}
