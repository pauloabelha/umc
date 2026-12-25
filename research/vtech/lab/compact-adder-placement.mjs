// Incremental model routing experiment, not a stock qualification.
// Every proposed output is made from real source Component instances;
// unresolved wires remain errors, never filled with synthetic geometry.
import {compactAdderBlueprint} from './compact-adder-blueprint.mjs';
import {b01Model} from './source-b01-fixture.mjs';
import {modelPortRoute,modelRoutePart} from './model-port-router.mjs';
import {partProjection} from './bound-scene.mjs';
import {Circuit} from '../../../src/circuit.js';
import {BoundAssembly,modelHousingGeometry} from './bound-assembly.mjs';
import {yawVector,add} from '../../../src/geometry/transforms.js';
import {straightTrack} from '../../../src/components/straight-track.js';

const U=.03,k=p=>p.join(','),round=p=>p.map(v=>Math.round(v/U));
const coreLocations={
 b0:[0,0,0],b1:[18,0,0],b2:[36,0,0],
 dm0:[8,0,20],dm1:[28,0,20],
 s0:[0,0,48],s1:[18,0,48],s2:[36,0,48],s3:[54,0,48],
 im0:[8,0,68],im1:[28,0,68],im2:[48,0,68],
};
// Core locations and source recipes are explicit; a part occupies actual
// projected model cells. This coarse screen is conservative, not exact
// mesh collision or a guarantee of mechanical clearance.
function modelCells(component,yaw,includeHousing=false){
 const i=component.instantiate('probe',{yaw}),c=new Circuit([i]);
 return [...partProjection({id:i.id,geometry:[...c.bodies(),...(includeHousing?modelHousingGeometry(c,i):[])]},{unit:U}).cells.values()].map(v=>[v.x,v.y,v.z]);
}
const distance=(a,b)=>Math.max(...a.map((x,i)=>Math.abs(x-b[i])));
export function tryCompactPlacement(a,b,{maxNodes=80000,seamTolerance=2,order=null,receiver,locations=coreLocations,stubs=false,stubCells=2,stubLengths={},stubRecipes={},orientations={},bounds=[[-26,-16,-26],[80,22,94]],stubSkip=[],blueprint=compactAdderBlueprint,selfAvoid=true,forbidDirectLiftChain=false,snapGrid=false,sourcePattern=false,reserveJunctions=false,includeHousing=false,supportAware=false,supportBaseY=-.18,onRoute=()=>{}}={}){
 const graph=blueprint(a,b,{receiver}),instances=[],wires=[],occupied=new Map(),cache=new Map(),sets=new Map(),supportOccupied=new Map(),supportCache=new Map(),audit=[],recipes=new Map();
 const offsets=(component,yaw,name)=>{
  const key=name+'/'+Math.round(yaw/(Math.PI/2));if(!cache.has(key))cache.set(key,modelCells(component,yaw,includeHousing));
  return cache.get(key);
 };
 const cells=(component,yaw,position,name)=>{
  const p=round(position);return offsets(component,yaw,name).map(q=>q.map((x,i)=>x+p[i]));
 };
 // Exact same estimated stack shape and datum as structural-stack-planner.
 // This is a conservative keep-out, not an assertion of stock fit.
 const supportCells=(component,yaw,position)=>{
  if(!supportAware||component.name!=='B01 Straight support — model')return [];
  const key=round(position).join(',')+'/'+Math.round(yaw/(Math.PI/2));
  if(supportCache.has(key))return supportCache.get(key);
  const b=add(position,yawVector(component.evidence.mount.bottom,yaw));
  const levels=Math.round((b[1]-supportBaseY)/.06);
  if(levels<0||Math.abs(b[1]-supportBaseY-levels*.06)>1e-8)return null;
  const all=new Map();
  for(let j=0;j<levels;j++){const p=[b[0]-.03,b[1]-j*.06,b[2]];
   for(const v of cells(b01Support,0,p,'B01-support'))all.set(k(v),v);
  }
  const r=[...all.values()];supportCache.set(key,r);return r;
 };
 const b01Support=b01Model();
 const supportConflicts=(component,yaw,position,name,detail=false)=>{
  if(!supportAware)return false;
  const body=cells(component,yaw,position,name),sup=supportCells(component,yaw,position);
  if(!sup)return detail?'below-base or off-grid':true;
  const hit=body.find(p=>supportOccupied.has(k(p)));if(hit)return detail?'body '+k(hit)+' crosses '+supportOccupied.get(k(hit)):true;
  const at=sup.find(p=>occupied.has(k(p))||supportOccupied.has(k(p)));
  return at?(detail?'support '+k(at)+' crosses '+[...(occupied.get(k(at))??[]),supportOccupied.get(k(at))].filter(Boolean).join(','):true):false;
 };
 const register=(instance,name)=>{
  if(supportAware){const sup=supportCells(instance.component,instance.yaw,instance.position);if(!sup)throw Error('Unsupported datum '+instance.id);for(const p of sup)supportOccupied.set(k(p),instance.id);}
  for(const p of cells(instance.component,instance.yaw,instance.position,name)){
   const key=k(p),old=occupied.get(key);
   if(old)old.add(instance.id);else occupied.set(key,new Set([instance.id]));
  }
 };
 for(const [id,component] of graph.defs){
  const p=locations[id];
  if(!p)throw Error('Missing fixed functional placement '+id);
  const inst=component.instantiate(id,{position:p.map(x=>x*U),yaw:orientations[id]??0});
  instances.push(inst);register(inst,id);recipes.set(id,{kind:"core",name:id});
 }
 let core=new Circuit(instances),routedWires=graph.wires;
 if(stubs){
  // Reserve real physical straight pieces at every used functional port.
  // This prevents earlier routes from occupying a later entrance.
  function attachStub(ep,id,isOutput){
   const cellsCount=stubLengths[id]??stubCells,chosen=stubRecipes[id],
    stubDef=chosen?modelRoutePart(chosen):straightTrack({length:cellsCount*U}),stubName=chosen??'stub-'+cellsCount;
   if(chosen&&!['straight-2','straight-4','curve-left','curve-right','carry-curve-left','carry-curve-right'].includes(chosen))throw Error('Unsupported approach recipe '+chosen);
   const f=core.port(ep.component,ep.port),n=f.normal;
   const targetNormal=isOutput?n:n.map(x=>-x),localNormal=isOutput?stubDef.ports.in.normal.map(x=>-x):stubDef.ports.out.normal,
    yaw=Math.atan2(-targetNormal[2],targetNormal[0])-Math.atan2(-localNormal[2],localNormal[0]),
    localPort=isOutput?stubDef.ports.in:stubDef.ports.out,
    v=yawVector(localPort.position,yaw),pos=f.position.map((x,i)=>x-v[i]),
    p=stubDef.instantiate(id,{position:pos,yaw}),mouth=round(f.position);
   for(const q of cells(p.component,p.yaw,p.position,stubName)){
    const owners=occupied.get(k(q));if(!owners)continue;
    for(const owner of owners)if(owner!==ep.component||distance(q,mouth)>seamTolerance)
     return {error:'Stub interference '+id+' with '+owner+' at '+q.join(',')};
   }
   if(supportConflicts(p.component,p.yaw,p.position,stubName))return {error:'Stub support conflict '+id+': '+supportConflicts(p.component,p.yaw,p.position,stubName,true)};
   instances.push(p);register(p,stubName);recipes.set(id,chosen?{kind:'route',name:chosen}:{kind:'stub',cells:cellsCount});
   if(isOutput)wires.push({from:ep,to:{component:id,port:'in'}});
   else wires.push({from:{component:id,port:'out'},to:ep});
   if(reserveJunctions){
    const bd=b01Model(),farPort=stubDef.ports[isOutput?'out':'in'],
     farPos=add(pos,yawVector(farPort.position,yaw)),farNormal=yawVector(farPort.normal,yaw),
     d=isOutput?farNormal:farNormal.map(x=>-x),byaw=Math.atan2(-d[2],d[0]),
     where=isOutput?farPos:farPos.map((x,i)=>x-d[i]*.06),
     junction=bd.instantiate(id+'-B01',{position:where,yaw:byaw}),join=round(farPos);
    for(const q of cells(bd,byaw,where,'B01')){
     const owners=occupied.get(k(q));if(!owners)continue;
     for(const owner of owners)if(owner!==id||distance(q,join)>seamTolerance)return {error:'Reserved junction interference '+junction.id+' with '+owner+' at '+q.join(',')};
    }
    if(supportConflicts(bd,byaw,where,'B01'))return {error:'Reserved junction support conflict '+junction.id+': '+supportConflicts(bd,byaw,where,'B01',true)};
    instances.push(junction);register(junction,'B01');recipes.set(junction.id,{kind:'route',name:'B01'});
    if(isOutput)wires.push({from:{component:id,port:'out'},to:{component:junction.id,port:'in'}});
    else wires.push({from:{component:junction.id,port:'out'},to:{component:id,port:'in'}});
    return {endpoint:{component:junction.id,port:isOutput?'out':'in'}};
   }
   return {endpoint:{component:id,port:isOutput?'out':'in'}};
  }
  routedWires=[];
  for(const [n,w] of graph.wires.entries()){
   if(stubSkip.includes(n)||graph.fixedEdges?.includes(n)){routedWires.push(w);continue;}
   const a=attachStub(w.from,'exitStub'+n,true);if(a.error)return {status:'unresolved',audit,reason:a.error};
   const b=attachStub(w.to,'entryStub'+n,false);if(b.error)return {status:'unresolved',audit,reason:b.error};
   routedWires.push({from:a.endpoint,to:b.endpoint});
  }
  core=new Circuit(instances,{connections:wires});
 }
 const routeOrder=order??routedWires.map((_,i)=>i);
 for(const n of routeOrder){
  const w=routedWires[n],from=core.port(w.from.component,w.from.port),to=core.port(w.to.component,w.to.port);
  if(graph.fixedEdges?.includes(n)){
   try{new Circuit([instances.find(i=>i.id===w.from.component),instances.find(i=>i.id===w.to.component)],{connections:[w]});}
   catch(e){return {status:'unresolved',audit,reason:'Fixed stack does not mate: '+e.message};}
   wires.push(w);audit.push({edge:n,from:w.from,to:w.to,status:'port-mated-model-route',visited:0,parts:0});continue;
  }
  const s=round(from.position),t=round(to.position),allow=({recipe,component,position,yaw,prior})=>{
   if(forbidDirectLiftChain&&recipe==='lift-M09'&&prior?.def?.name==='lift-M09')return false;
   const candidate=cells(component,yaw,position,recipe);
   if(supportConflicts(component,yaw,position,recipe)){
    if(process.env.DEBUG_EDGE===String(n)&&!prior?.prev)console.error(JSON.stringify({edge:n,recipe,position,reason:supportConflicts(component,yaw,position,recipe,true)}));
    return false;
   }
   const newSupport=supportCells(component,yaw,position);
   const newSupportSet=new Set(newSupport?.map(k)),candidateSet=new Set(supportAware?candidate.map(k):[]);
   for(const p of candidate){
    const owners=occupied.get(k(p));if(!owners)continue;
    for(const owner of owners){
     if(owner===w.from.component&&distance(p,s)<=seamTolerance)continue;
     if(owner===w.to.component&&distance(p,t)<=seamTolerance)continue;
     if(process.env.DEBUG_EDGE===String(n)&&!prior?.prev)console.error(JSON.stringify({edge:n,recipe,position,reason:'body '+k(p)+' crosses '+owner}));
     return false;
    }
   }
   if(selfAvoid){
    // Use exactly the same model-derived occupancy for route history.
    // Pose-only A* still merges alternative histories, so search failure
    // is not a complete impossibility proof.
    let node=prior,immediate=true;
    const mouth=round(position);
    while(node?.prev){
     const d=node.prev.d,p0=node.prev.p,name=node.def.name,
      qyaw=-d*Math.PI/2,cacheKey=name+'/'+Math.round(qyaw/(Math.PI/2));
     let set=sets.get(cacheKey);if(!set){set=new Set(offsets(node.def.part,qyaw,name).map(k));sets.set(cacheKey,set);}
     for(const cell of candidate){
      if(immediate&&distance(cell,mouth)<=seamTolerance)continue;
      if(set.has(k(cell.map((v,i)=>v-p0[i]))))return false;
     }
     if(supportAware){
      const pp=p0.map(v=>v*U),previousSupport=supportCells(node.def.part,qyaw,pp);
      if(!previousSupport)return false;
      if(previousSupport.some(v=>newSupportSet.has(k(v))||candidateSet.has(k(v))))return false;
      if(newSupport?.some(v=>set.has(k(v.map((c,i)=>c-p0[i])))))return false;
     }
     node=node.prev;immediate=false;
    }
   }
   return true;
  };
  const r=modelPortRoute(from,to,{id:'wire'+n,maxNodes,allow,bounds,snapGrid,sourcePattern,firstKind:w.from.component.endsWith('-B01')?'block':w.from.component.startsWith('exitStub')?'rail':'functional',lastKind:w.to.component.endsWith('-B01')?'block':w.to.component.startsWith('entryStub')?'rail':'functional'});
  const info={edge:n,from:w.from,to:w.to,status:r.status,visited:r.visited,parts:r.instances.length};
  audit.push(info);onRoute(info);
  if(r.status==='unresolved')return {status:'unresolved',audit,placedCore:locations,reason:'No route for '+n+': '+r.reason};
  // Record any overlap among pieces within this path, except local mouth
  // joins. These are conservative cell overlaps, not swept-volume results.
  const local=new Map();
  for(let i=0;i<r.instances.length;i++){
   const p=r.instances[i],occupiedHere=cells(p.component,p.yaw,p.position,r.recipes[i]);
   const mouth=round(p.position);
   for(const q of occupiedHere){
    const prev=local.get(k(q));
    if(prev!==undefined&&(prev!==i-1||distance(q,mouth)>seamTolerance)){
     return {status:'unresolved',audit,reason:'Conservative route self-overlap at '+p.id+', '+q.join(',')};
    }
    local.set(k(q),i);
   }
  }
  for(let i=0;i<r.instances.length;i++){const p=r.instances[i];instances.push(p);register(p,r.recipes[i]);recipes.set(p.id,{kind:"route",name:r.recipes[i]});}
  wires.push(...r.wires);
  if(r.instances.length)wires.push({from:w.from,to:{component:r.instances[0].id,port:'in'}},{from:{component:r.instances.at(-1).id,port:'out'},to:w.to});
  else wires.push(w);
 }
 const c=new Circuit(instances,{connections:wires});
 // This certifies every exact port mate and all geometry identities; support
 // and full swept-body clearance and actual stock compatibility remain open.
 const assembly=new BoundAssembly(c,{entry:graph.entry,externalOutputs:[graph.halt,graph.fault]});
 const plan={format:'umc-placed-model-candidate-v1',placements:instances.map(i=>({id:i.id,position:[...i.position],yaw:i.yaw,recipe:recipes.get(i.id)})),wires,
  entry:graph.entry,halt:graph.halt,fault:graph.fault,clearanceCertified:false,stockFit:false,
  qualification:'Modeled port frames agree; not stock connector fit, swept clearance, or support certification.'};
 return {status:'port-mated-model-candidate',assembly,audit,plan,clearanceCertified:false,stockFit:false};
}
