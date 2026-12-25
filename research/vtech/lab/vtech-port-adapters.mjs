// Static geometric connection proposal, not a stock-fit or clearance proof.
// A named model mouth is distinct from the certified logical datum socket;
// every rendered transfer explicitly exposes both and the connecting pieces.
const equal=(a,b)=>a.every((x,i)=>Math.abs(x-b[i])<1e-9);
const add=(a,b,k=1)=>a.map((x,i)=>x+k*b[i]);
const kind=(a,b)=>b[1]>a[1]+1e-9?'powered-up':Math.abs(b[1]-a[1])<1e-9?'level-adapter':'descending-ramp';
function segments(points){return points.slice(1).flatMap((b,i)=>equal(points[i],b)?[]:[{kind:kind(points[i],b),from:points[i],to:b}]);}
export function adapterPath(port,socket,direction){
 if(!port||port.position.length!==3||port.normal.length!==3||!port.position.every(Number.isFinite))throw Error('Missing model mouth');
 const mouth=port.position,normal=port.normal,stub=add(mouth,normal,.7),end=[socket[0],0,socket[2]];
 // The local mouth exit normal is honored, then a short routing proposal
 // behind the datum line. No implicit teleport or assertion of physical fit.
 const clearance=[stub[0],stub[1],stub[2]];
 const behind=[stub[0],Math.max(stub[1],.8),-2.2];
 const atSocket=[end[0],Math.max(stub[1],.8),-2.2];
 const approach=[end[0],Math.max(stub[1],.8),0];
 let points=[mouth,clearance,behind,atSocket,approach,end];
 if(direction==='input')points=points.reverse();
 const path=segments(points);
 if(!path.length||!equal(path[0].from,direction==='input'?socket:mouth)||!equal(path.at(-1).to,direction==='input'?mouth:socket))throw Error('Adapter disconnected');
 for(let i=1;i<path.length;i++)if(!equal(path[i-1].to,path[i].from))throw Error('Adapter gap');
 return path;
}
export function anchorPorts(ports,anchor){return Object.fromEntries(Object.entries(ports).map(([id,p])=>[id,{position:add(anchor,p.position),normal:p.normal,direction:p.direction,evidence:p.evidence}]));}
export function connectStaticRoom(layout,modelPorts,liftPorts){
 const routes=layout.routes.map(r=>{
  const from=modelPorts.get(r.from),to=modelPorts.get(r.to);if(!from||!to)throw Error('Unmapped mouth: '+r.from+' → '+r.to);
  const socketA=layout.ports.get(r.from),socketB=layout.ports.get(r.to);
  const out=adapterPath(from,socketA,'output'),input=adapterPath(to,socketB,'input');
  // The documented model M09 exposes its own inlet and outlet. Place it by
  // its true model inlet; its outlet is separate and joined explicitly to
  // the remaining conditional powered ascent. Its modeled rise is NOT
  // sufficient by itself for the whole long shaft.
  const anchor=socketA.map((x,i)=>x-liftPorts.in.position[i]),mouth=anchorPorts(liftPorts,anchor),upper=mouth.out.position;
  if(!equal(mouth.in.position,socketA))throw Error('Lift inlet gap');
  const ascentEnd=r.segments[0].to;
  const forward=add(upper,mouth.out.normal,.7),around=[forward[0],forward[1],-2.2],back=[socketA[0],forward[1],-2.2],returnToColumn=[socketA[0],forward[1],socketA[2]];const liftExit=segments([upper,forward,around,back,returnToColumn,ascentEnd]);
  if(!liftExit.length||!equal(liftExit[0].from,upper)||!equal(liftExit.at(-1).to,ascentEnd))throw Error('Lift outlet gap');
  const chain=[...out,{kind:'wheel-model',from:mouth.in.position,to:upper},...liftExit,...r.segments.slice(1),...input];
  for(let i=1;i<chain.length;i++)if(!equal(chain[i-1].to,chain[i].from))throw Error('Model connection gap at '+r.id);
  if(!equal(chain[0].from,from.position)||!equal(chain.at(-1).to,to.position))throw Error('Mouth mismatch');
  return {...r,chain,anchor,out,input,liftExit,segments:[...out,...liftExit,...r.segments.slice(1),...input]};
 });
 return {routes,connectedMouths:routes.length*2,wheelModels:routes.length,stockFit:false,clearance:false};
}
