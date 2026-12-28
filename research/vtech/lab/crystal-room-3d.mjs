// Orbitable software 3-D renderer: one actual 3-D manifest, no WebGL required,
// no physics engine. Camera projection is independent of semantic execution.
// Room ports/routing are conditional, not a stock-fit or support certificate.
import * as THREE from 'three';
import {elaborateRoom,nativeEventPath,canonicalRoomPosition} from './room-topology.mjs';
import {ferry} from '../../../src/components/ferry.js';
import {tGate} from '../../../src/components/t-gate.js';
import {connectStaticRoom,anchorPorts} from './vtech-port-adapters.mjs';
import {tGateMechanism} from '../../../src/components/t-gate-mechanism.js';
import {mergeTrack} from '../../../src/components/merge-track.js';
import {modeledLiftStack} from './modeled-lift-stack.mjs';
import {voxelizeBoxFaces,voxelSurface,indexVoxelOwners} from './voxel-projector.mjs';
const V=x=>new THREE.Vector3(...x),Q=x=>new THREE.Quaternion(...x);
const faces=[[0,2,3,1],[4,5,7,6],[0,1,5,4],[2,6,7,3],[0,4,6,2],[1,3,7,5]];
const roleColor={'barrel':'#8dc92f','sorter':'#f3c22b','phase lever':'#2563EB','data lever':'#2563EB','merge':'#258bd6','boundary exit':'#9aaea3','boundary inlet':'#9aaea3'};
const runColor={'powered-up':'#3730A3','descending-ramp':'#d85044','gravity-down':'#258bd6','level-adapter':'#258bd6'};
function boxPolys(p,size,color,rotation=new THREE.Quaternion(),tag=null){
 const center=V(p),verts=Array.from({length:8},(_,i)=>new THREE.Vector3(...size.map((s,j)=>s*(i>>j&1?.5:-.5))).applyQuaternion(rotation).add(center));
 return faces.map(f=>({v:f.map(i=>verts[i]),color,tag}));
}
function bodyPolys(shape,pos,rot,color,tag){
 if(shape.kind==='compound')return shape.children.flatMap(c=>bodyPolys(c.shape,V(c.position).applyQuaternion(rot).add(pos),rot.clone().multiply(Q(c.rotation)),color,tag));
 if(shape.kind==='box')return boxPolys(pos.toArray(),shape.size,color,rot,tag);
 return [];
}
function bodyModel(bodies,{override=null,scale=1/.06,ports={}}={}){
 const polys=bodies.flatMap(b=>bodyPolys(b.shape,V(b.position),Q(b.rotation),override??b.color??'#8da59a',b.id));
 const bounds=new THREE.Box3().setFromPoints(polys.flatMap(p=>p.v)),center=bounds.getCenter(new THREE.Vector3());
 // Reference-origin conversion, explicitly retain model geometry proportions.
 const base=new THREE.Vector3(center.x,bounds.min.y,center.z);
 for(const p of polys)p.v=p.v.map(v=>v.clone().sub(base).multiplyScalar(scale));polys.ports=Object.fromEntries(Object.entries(ports).map(([id,p])=>[id,{...p,position:V(p.position).sub(base).multiplyScalar(scale).toArray(),evidence:'Existing Component model port; stock fit open'}]));return polys;
}
const copyAt=(polys,anchor)=>polys.map(p=>({...p,v:p.v.map(v=>v.clone().add(V(anchor)))}));
function makeLever(bit){const s=tGateMechanism('lever',{initialState:bit?'right':'left'});return bodyModel(s.bodies.map(b=>b.stateVisual?{...b,rotation:new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),bit?.4:-.4).toArray()}:b),{override:'#8dc92f',ports:tGate().ports});}
const lever=[makeLever(0),makeLever(1)];
for(const p of Object.keys(lever[0].ports))if(lever[0].ports[p].position.some((v,i)=>Math.abs(v-lever[1].ports[p].position[i])>1e-9))throw Error('Fixed lever port changed with retained pose');
const ferryComponent=ferry(),mergeComponent=mergeTrack();
const wheel=bodyModel(ferryComponent.physical('M09').bodies,{ports:ferryComponent.ports});
const merger=bodyModel(mergeComponent.physical('merge').bodies,{ports:mergeComponent.ports});
export const roomScoopProfile=[[-1.25,.32,.35],[-.72,.17,.43],[-.15,.02,.51],[.45,-.10,.58],[.86,-.11,.58],[1.10,.01,.50],[1.21,.16,.36]];
function barProfile(){
 const profile=roomScoopProfile,p=[];
 for(let i=0;i<profile.length-1;i++){
  const [x,y,w]=profile[i],[X,Y,W]=profile[i+1],a=Math.atan2(Y-y,X-x),L=Math.hypot(X-x,Y-y),q=new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),a);
  p.push(...boxPolys([(x+X)/2,(y+Y)/2+.3,0],[L+.016,.07,w+W],'#8dc92f',q));
  for(const side of [-1,1])p.push(...boxPolys([(x+X)/2,(y+Y)/2+.5,side*(w+W)/2],[L+.025,.34,.07],'#8dc92f',q));
 }
 p.push(...boxPolys([0,.1,0],[.7,.2,.6],'#f3c22b'));p.ports={in:{position:[-1.25,.62,0],normal:[-1,0,0],direction:'input',evidence:'M18 modeled scoop inlet; not measured'},out:{position:[1.23,.55,0],normal:[1,0,0],direction:'output',evidence:'M18 modeled lip; tip/catch contract unqualified'}};return p;
}
const barrel=barProfile();
function sortProfile(){const q=new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),-.20),p=boxPolys([0,.55,0],[2,.12,.38],'#f3c22b',q);for(const z of [-.21,.21])p.push(...boxPolys([0,.68,z],[2,.14,.07],'#f3c22b',q));for(const x of [-1,1])p.push(...boxPolys([x,.32,0],[.3,.34,.44],'#f3c22b'));return p;}
const sorter=sortProfile();
// Provisional source-layout catch under the M56 rail, not a measured stock socket.
const sorterLower=[[-.95,.48,0],[-.66,.30,-.15],[-.25,.12,-.56],[-.2,.03,-.9]];
for(let j=0;j<sorterLower.length-1;j++)sorter.push(...routeGeometry({kind:'descending-ramp',from:sorterLower[j],to:sorterLower[j+1]}));
sorter.ports={in:{position:[-1,.77,0],normal:[-1,0,0],direction:'input',evidence:'M56 modeled strip entrance'},pass:{position:[1,.35,0],normal:[1,0,0],direction:'output',evidence:'M56 upper modeled discharge; stock capture unqualified'},drop:{position:sorterLower.at(-1),normal:[0,0,-1],direction:'output',evidence:'Candidate T17 lower catch from lab fixture; stock capture unqualified'}};

function routeGeometry(seg){
 const a=V(seg.from),b=V(seg.to),d=b.clone().sub(a),length=d.length(),mid=a.clone().lerp(b,.5);
 if(length===0)return [];
 // A continuous conditional transport envelope follows the exact path;
 // it is a run, not a claimed single stock piece. The M09 wheel at its foot
 // is the existing source-grounded model, not a claim of enough lift rise.
 const q=new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0,1,0),d.normalize());
 if(seg.kind==='powered-up')return boxPolys(mid.toArray(),[.65,length,.65],runColor[seg.kind],q);
 const f=boxPolys(mid.toArray(),[.55,length,.30],runColor[seg.kind],q);
 const side=new THREE.Vector3(1,0,0).applyQuaternion(q);
 for(const sign of [-1,1])f.push(...boxPolys(mid.clone().addScaledVector(side,.28*sign).toArray(),[.12,length,.4],runColor[seg.kind],q));
 return f;
}
// One manifest of source solids. Display modes cannot create alternative
// geometry; voxelization is a sparse derived representation of each record.
function group(id,polys){return {id,polys,cells:null};}
const light=new THREE.Vector3(-.4,.8,.55).normalize();
function faceColor(p){const a=p.v[1].clone().sub(p.v[0]),b=p.v[2].clone().sub(p.v[0]),n=a.cross(b).normalize(),factor=.70+.30*Math.abs(n.dot(light));const c=new THREE.Color(p.color);c.multiplyScalar(factor);return '#'+c.getHexString();}
export function roomGeometryManifest(layout=elaborateRoom()){
  const modelPorts=new Map();
  const staticPieces=layout.pieces.map(p=>{
   const variants=[0,1].map(bit=>{const boundary=p.role.startsWith('boundary'),col=roleColor[p.role]??'#87998f',model=p.id==='B'?barrel:['X','S0','S1'].includes(p.id)?sorter:p.role.includes('lever')?lever[bit]:p.role==='merge'?merger:null,a=p.anchor;
    return group('piece/'+p.id,model?copyAt(model,a):boxPolys([a[0],.8,a[2]],[1.4,1.6,1.4],col));});
   let ports;
   if(p.id==='B')ports=barrel.ports;
   else if(['X','S0','S1'].includes(p.id))ports={in:sorter.ports.in,control:sorter.ports.pass,helper:sorter.ports.drop};
   else if(p.role.includes('lever')){const q=lever[0].ports;ports=p.id==='C'?{in:q.in,return:q.left,exit:q.right}:p.id==='H'?{in:q.in,data:q.left,return:q.right}:{in:q.in,left:q.left,right:q.right};}
   else if(p.role==='merge')ports=merger.ports;
   else ports=Object.fromEntries([...p.inputs,...p.outputs].map((n,i)=>[n,{position:[i===0?-.7:.7,.8,0],normal:[i===0?-1:1,0,0],direction:p.inputs.includes(n)?'input':'output',evidence:'Boundary adapter proposal'}]));
   for(const [name,mouth] of Object.entries(anchorPorts(ports,p.anchor)))modelPorts.set(p.id+'.'+name,mouth);
   return {p,variants};
  });
  const connections=connectStaticRoom(layout,modelPorts,wheel.ports);
  // Route centrelines are planning data ONLY. None of these segments is a
  // selected physical track piece, nor a valid voxel owner. Keep modeled
  // wheel instances separate from provisional links, without inventing
  // physical connections or long diagonal track shapes.
  const staticRuns=connections.routes.map(r=>({id:r.id,unbuiltSegments:r.segments,groups:[group('route/'+r.id+'/lift-model',copyAt(wheel,r.anchor))]}));
 return {modelPorts,staticPieces,connections,staticRuns,liftPorts:wheel.ports};
}
export class RoomAssembly3D {
 constructor(canvas,info,{complementPose=false,compactSchematic=false}={}){
  this.complementPose=complementPose;this.compactSchematic=compactSchematic;this.canvas=canvas;this.info=info;this.layout=elaborateRoom();this.enabled=false;this.data=null;
  this.yaw=.52;this.pitch=.39;this.zoom=1;this.pan=[0,0];this.target=V([this.layout.bounds[0]/2,this.layout.bounds[1]*.40,this.layout.bounds[2]/2]);this.focused=false;
  this.pointers=new Map();this.lastPinch=null;this.topMode=false;this.tapStart=null;this.multiTouch=false;this.pickFaces=[];this.selectedOwner=null;this.following=false;this.onManualFocus=null;this.showRoutingSketch=false;
  Object.assign(this,roomGeometryManifest(this.layout));
  if(this.compactSchematic)this.compact();
  const parts=[...this.staticPieces.flatMap(p=>p.variants),...this.staticRuns.flatMap(r=>r.groups)];
  this.partBounds=new THREE.Box3().setFromPoints(parts.flatMap(r=>r.polys.flatMap(p=>p.v)));
  this.partExtent=this.partBounds.getSize(new THREE.Vector3());this.target=this.partBounds.getCenter(new THREE.Vector3());
  if(this.compactSchematic){for(const p of this.modelPorts.values())this.partBounds.expandByPoint(V(p.position));this.target=this.partBounds.getCenter(new THREE.Vector3());}
  this.installControls();
 }
 compact(){
  // Only a compact logical embedding. Every actual model mouth and the
  // corresponding solid is translated together; lines denote exact wires.
  // No solid track, lift, support or stock-fit claim is introduced.
  const positions={
   L:[-10,0,-10],S:[10,0,-10],B:[-5,0,-3],X:[0,0,-3],
   C:[-5,0,3],H:[0,0,3],D:[5,0,3],S0:[3,0,9],S1:[9,0,9],
   '0':[-1,0,14],'1':[9,0,14],Lexit:[-10,0,9],
   merge0:[-10,0,-3],merge1:[-10,0,3],merge2:[-5,0,-9],
   merge3:[0,0,-9],merge4:[8,0,-3]
  };
  for(const {p,variants} of this.staticPieces){
   const anchor=positions[p.id];if(!anchor)throw Error('Missing schematic owner '+p.id);
   const delta=anchor.map((x,i)=>x-p.anchor[i]);
   for(const r of variants){
    r.polys=p.role.startsWith('boundary')?[]:copyAt(r.polys,delta);r.cells=null;
   }
   for(const port of [...p.inputs,...p.outputs]){
    const mouth=this.modelPorts.get(p.id+'.'+port);
    if(mouth)mouth.position=mouth.position.map((x,i)=>x+delta[i]);
   }
   p.anchor=anchor;
  }
  // One explicit line per actual route between named model mouths.
  // It is not a physical track; the geometry qualification remains open.
  this.staticRuns=this.layout.routes.map(r=>({id:r.id,groups:[],unbuiltSegments:[{
   kind:'level-adapter',from:this.modelPorts.get(r.from).position,to:this.modelPorts.get(r.to).position
  }]}));
  this.showRoutingSketch=true;
 }
 installControls(){const c=this.canvas;c.addEventListener('wheel',e=>{if(!this.enabled)return;e.preventDefault();this.changeZoom(Math.exp(-e.deltaY*.002));},{passive:false});
  c.addEventListener('pointerdown',e=>{if(!this.enabled)return;c.setPointerCapture(e.pointerId);if(this.pointers.size===0){this.tapStart=[e.clientX,e.clientY];this.multiTouch=false;}this.pointers.set(e.pointerId,[e.clientX,e.clientY]);if(this.pointers.size>1){this.multiTouch=true;this.lastPinch=this.pinch();}});
  c.addEventListener('pointermove',e=>{if(!this.enabled||!this.pointers.has(e.pointerId))return;const old=this.pointers.get(e.pointerId);this.pointers.set(e.pointerId,[e.clientX,e.clientY]);if(this.pointers.size===2){const p=this.pinch();if(this.lastPinch&&this.lastPinch.d>1){this.zoom=Math.max(.35,Math.min(120,this.zoom*p.d/this.lastPinch.d));this.pan[0]+=p.x-this.lastPinch.x;this.pan[1]+=p.y-this.lastPinch.y;}this.lastPinch=p;}else{if(e.shiftKey||this.topMode){this.pan[0]+=e.clientX-old[0];this.pan[1]+=e.clientY-old[1];}else{this.yaw+=(e.clientX-old[0])*.008;this.pitch=Math.max(-1.35,Math.min(1.35,this.pitch+(e.clientY-old[1])*.008));}}this.draw();});
  const release=e=>{const tap=e.type==='pointerup'&&!this.multiTouch&&this.tapStart&&this.pointers.size===1&&Math.hypot(e.clientX-this.tapStart[0],e.clientY-this.tapStart[1])<6;this.pointers.delete(e.pointerId);this.lastPinch=null;if(tap)this.pick(e.clientX,e.clientY);if(!this.pointers.size)this.tapStart=null;};c.addEventListener('pointerup',release);c.addEventListener('pointercancel',release);c.addEventListener('dblclick',()=>{if(this.enabled)this.focus();});
 }
 pinch(){const [a,b]=[...this.pointers.values()];return {d:Math.hypot(a[0]-b[0],a[1]-b[1]),x:(a[0]+b[0])/2,y:(a[1]+b[1])/2};}
 setRoutingSketch(on){this.showRoutingSketch=on;this.draw();}
 fit(w,h){
  if(this.compactSchematic){
   const yaw=this.topMode?0:this.yaw,pitch=this.topMode?Math.PI/2:this.pitch,cs=Math.cos(yaw),sn=Math.sin(yaw),cp=Math.cos(pitch),sp=Math.sin(pitch);
   const points=[...this.modelPorts.values()].map(p=>V(p.position));
   for(const r of this.staticPieces)for(const variant of r.variants)for(const face of variant.polys)points.push(...face.v);
   const projected=points.map(v=>[cs*v.x-sn*v.z,cp*v.y-sp*(sn*v.x+cs*v.z)]);
   const span=i=>Math.max(...projected.map(p=>p[i]))-Math.min(...projected.map(p=>p[i]));
   return Math.min((w-64)/Math.max(1,span(0)),(h-90)/Math.max(1,span(1)));
  }
  const e=this.partExtent;return Math.min(w/(e.x+e.z+14),h/(e.y+10));
 }
 changeZoom(f){this.zoom=Math.max(.35,Math.min(120,this.zoom*f));this.draw();}
 reset({yaw=.52,pitch=.39}={}){this.following=false;this.yaw=yaw;this.pitch=pitch;this.zoom=1;this.pan=[0,0];this.target=this.partBounds.getCenter(new THREE.Vector3());this.focused=false;this.selectedOwner=null;this.canvas.dataset.selectedOwner='';this.draw();}
 hitAt(x,y){
  function inside(p){let hit=false;for(let i=0,j=p.length-1;i<p.length;j=i++){const [a,b]=p[i],[c,d]=p[j];if((b>y)!==(d>y)&&x<(c-a)*(y-b)/(d-b)+a)hit=!hit;}return hit;}
  // Reverse paint order matches visible software-projected faces.
  for(let i=this.pickFaces.length-1;i>=0;i--){const f=this.pickFaces[i];if(f.owners?.length&&inside(f.pp))return f;}return null;
 }
 pick(clientX,clientY){
  const r=this.canvas.getBoundingClientRect(),x=(clientX-r.left)*this.canvas.width/r.width,y=(clientY-r.top)*this.canvas.height/r.height,face=this.hitAt(x,y);
  if(!face)return;this.onManualFocus?.();this.focusOwner(face.owners[0]);
 }
 focusOwner(id){
  if(!this.data)return;
  const {state}=this.data,part=this.staticPieces.find(({p})=>'piece/'+p.id===id),bit=part?(part.p.id==='D'?state.bit:part.p.id==='C'?state.cPhase:part.p.id==='H'?state.hPhase:0):0;
  const rec=part?.variants[this.complementPose&&part.p.role.includes('lever')?1-bit:bit]??this.staticRuns.flatMap(r=>r.groups).find(g=>g.id===id);if(!rec)return;
  const bounds=new THREE.Box3().setFromPoints(rec.polys.flatMap(p=>p.v)),extent=bounds.getSize(new THREE.Vector3());this.target=bounds.getCenter(new THREE.Vector3());this.selectedOwner=id;this.canvas.dataset.selectedOwner=id;this.pan=[0,0];
  const w=this.canvas.width,h=this.canvas.height,fit=this.fit(w,h);this.zoom=Math.max(.35,Math.min(120,Math.min(w,h)*.60/(Math.max(extent.x,extent.y,extent.z,.7)*fit)));
  this.focused=true;this.draw();
 }
 focus(){if(!this.data)return;if(this.selectedOwner){this.focusOwner(this.selectedOwner);return;}const {state,event}=this.data,id=event?canonicalRoomPosition(event.before[event.who==='helper'?'helper':'control'],event.who==='helper'?'helper':'control'):canonicalRoomPosition(state.control,'control'),p=this.layout.pieces.find(p=>p.id===id)??this.layout.pieces[0];this.target=V(p.anchor).add(new THREE.Vector3(0,1,0));this.zoom=18;this.pan=[0,0];this.pitch=.44;this.focused=true;this.draw();}
 controlMouth(state){const id=canonicalRoomPosition(state.control,'control'),p=this.layout.pieces.find(p=>p.id===id);if(!p)return null;return {id,point:this.modelPorts.get(id+'.in')?.position??this.modelPorts.get(id+'.left')?.position??this.modelPorts.get(id+'.external')?.position??p.anchor};}
 setFollow(on){if(on&&!this.following){this.zoom=Math.max(18,this.zoom);this.selectedOwner=null;this.canvas.dataset.selectedOwner='';this.focused=true;}this.following=on;if(on&&this.data)this.centerControl();this.draw();}
 centerControl(){const loc=this.controlMouth(this.data.state);if(!loc)return;this.target=V(loc.point);this.pan=[0,0];}
 update(site,state,event,sprite,top=false){this.topMode=top;this.data={site,state,event,sprite};if(this.following)this.centerControl();this.draw();}
 draw(){
  if(!this.enabled||!this.data)return;
  const {site,state,event,sprite}=this.data,L=this.layout,canvas=this.canvas,c=canvas.getContext('2d'),rect=canvas.getBoundingClientRect(),d=Math.min(devicePixelRatio,1.5),w=Math.max(200,Math.round(rect.width*d)),h=Math.max(200,Math.round(rect.height*d));if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h;}
  const fit=this.fit(w,h),scale=fit*this.zoom;
  const yaw=this.topMode?0:this.yaw,pitch=this.topMode?Math.PI/2:this.pitch;const cs=Math.cos(yaw),sn=Math.sin(yaw),cp=Math.cos(pitch),sp=Math.sin(pitch);
  const project=v=>{const x=v.x-this.target.x,y=v.y-this.target.y,z=v.z-this.target.z,X=cs*x-sn*z,Z=sn*x+cs*z;return [w/2+X*scale+this.pan[0]*d,h/2-(cp*y-sp*Z)*scale+this.pan[1]*d,sp*y+cp*Z];};
  const active=event?new Set(nativeEventPath(L,event)):new Set(),polys=[],labels=[],control=canonicalRoomPosition(state.control,'control'),helper=canonicalRoomPosition(state.helper,'helper');
  c.fillStyle='#F4F3EF';c.fillRect(0,0,w,h);
  // Empty space is not a geometry instance. No solid datum plate or fake
  // support bases are added; only the existing modeled leaf/run solids.
  const manifest=[],voxelRecords=[],opacities=new Map(),voxels=!sprite,detail=this.zoom>7;let numCells=0,shared=0;
  // Optional visual pass for the booklet. The source records still drive picking, ports and voxels.
  const appearances=this.paintParts&&!voxels?[]:null;
  const add=(record,opacity=1)=>{appearances?.push(record);manifest.push(record.id);opacities.set(record.id,opacity);if(voxels){if(!record.cells)record.cells=voxelizeBoxFaces(record.polys);voxelRecords.push(record);return;}for(const p of record.polys)polys.push({...p,opacity,owners:[record.id]});};
  const unbuilt=[];
  for(const run of this.staticRuns){const a=active.has(run.id),r=L.routes[run.id],near=this.compactSchematic||Math.abs(r.segments[0].from[0]-this.target.x)<12||Math.abs(r.segments.at(-1).to[0]-this.target.x)<12;
   if(!this.focused||near){for(const g of run.groups)add(g,a?1:.8);if(this.showRoutingSketch)for(const seg of run.unbuiltSegments)unbuilt.push({seg,a});}}
  // Optional route sketch: a dashed, non-material overlay only. This cannot
  // enter geometryIds, voxelization, picking, or modeled-part accounting.
  c.save();c.setLineDash([4*d,5*d]);for(const {seg,a} of unbuilt){const A=project(V(seg.from)),B=project(V(seg.to));c.globalAlpha=a?.95:this.compactSchematic?.45:.15;c.strokeStyle=a&&this.compactSchematic?'#ff5500':seg.kind==='powered-up'?'#3730A3':'#547e77';c.lineWidth=a?2.5:1;c.beginPath();c.moveTo(...A.slice(0,2));c.lineTo(...B.slice(0,2));c.stroke();if(a&&this.compactSchematic){const dx=B[0]-A[0],dy=B[1]-A[1],len=Math.hypot(dx,dy);if(len>8){const ux=dx/len,uy=dy/len;c.beginPath();c.moveTo(B[0],B[1]);c.lineTo(B[0]-8*d*ux+3*d*uy,B[1]-8*d*uy-3*d*ux);c.lineTo(B[0]-8*d*ux-3*d*uy,B[1]-8*d*uy+3*d*ux);c.closePath();c.fillStyle='#ff5500';c.fill();}}}c.restore();
  canvas.dataset.routeOverlay=String(this.showRoutingSketch);canvas.dataset.unbuiltSegmentCount=String(this.staticRuns.reduce((n,r)=>n+r.unbuiltSegments.length,0));
  for(const {p,variants} of this.staticPieces){const bit=p.id==='D'?state.bit:p.id==='C'?state.cPhase:p.id==='H'?state.hPhase:0,a=p.anchor;
   if(!this.compactSchematic||!p.role.startsWith('boundary'))add(variants[this.complementPose&&p.role.includes('lever')?1-bit:bit]);
   const defaultMouth=this.modelPorts.get(p.id+'.in')??this.modelPorts.get(p.id+'.left')??this.modelPorts.get(p.id+'.external');const mp=defaultMouth?.position??a;
   labels.push({p:project(V(a).add(new THREE.Vector3(0,2.3,0))),marble:project(V(mp)),text:p.id,control:p.id===control,helper:p.id===helper});
  }
  // Published diagnostics record the same visible source instance IDs in both
  // modes. Count is the sparse union; conflicts preserve all model owners.
  canvas.dataset.geometryIds=manifest.join('|');
  if(voxels){
   const key=manifest.join('|')+':'+state.bit+':'+state.cPhase+':'+state.hPhase;
   if(!this.voxelCache||this.voxelCache.key!==key){const ix=indexVoxelOwners(voxelRecords);this.voxelCache={key,...ix,merged:voxelSurface(ix.cells),detail:null};}
   const cache=this.voxelCache;numCells=cache.cells.size;shared=cache.shared;
   const fs=detail?(cache.detail??=voxelSurface(cache.cells,{merge:false})):cache.merged;
   for(const p of fs)polys.push({...p,opacity:Math.max(...(p.owners??[]).map(id=>opacities.get(id)??1),0)});
  }
  canvas.dataset.voxelCount=voxels?String(numCells):'';canvas.dataset.sharedVoxelCount=voxels?String(shared):'';

  const visible=[];for(const p of polys){const pp=p.v.map(project);if(pp.every(v=>v[0]<-10)||pp.every(v=>v[0]>w+10)||pp.every(v=>v[1]<-10)||pp.every(v=>v[1]>h+10))continue;const depth=pp.reduce((a,v)=>a+v[2],0)/pp.length;visible.push({pp,depth,color:faceColor(p),opacity:p.opacity??1,voxel:p.voxel??false,owners:p.owners??[]});}
  visible.sort((a,b)=>a.depth-b.depth);this.pickFaces=visible;
  const shaded=appearances&&this.paintParts(c,appearances,{scale,yaw,pitch,d,labels});
  if(!shaded)for(const p of visible){c.globalAlpha=p.opacity;c.beginPath();p.pp.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.closePath();c.fillStyle=p.color;c.fill();if(this.selectedOwner&&p.owners.includes(this.selectedOwner)){c.strokeStyle='#FF5500';c.lineWidth=1.1;c.stroke();}else if(this.zoom>7){c.strokeStyle=p.voxel?'rgba(31,45,37,.27)':'rgba(32,45,38,.13)';c.lineWidth=p.voxel?.65:.45;c.stroke();}}
  c.globalAlpha=1;c.font=11*d+'px system-ui';c.textAlign='center';
  for(const p of labels){const [x,y]=p.p;if(x>=0&&x<=w&&y>=0&&y<=h){c.fillStyle='#253f34';c.fillText(p.text,x,y-4);}if(p.control||p.helper){for(const [i,on] of [p.control,p.helper].entries())if(on){const hx=p.marble[0]+(p.control&&p.helper?(i?1:-1)*5*d:0),hy=p.marble[1],g=c.createRadialGradient(hx,hy,2*d,hx,hy,18*d),rgb=i?'0,200,255':'255,85,0';g.addColorStop(0,'rgba('+rgb+',.55)');g.addColorStop(.35,'rgba('+rgb+',.23)');g.addColorStop(1,'rgba('+rgb+',0)');c.fillStyle=g;c.fillRect(hx-18*d,hy-18*d,36*d,36*d);c.beginPath();c.arc(hx,hy,5*d,0,Math.PI*2);c.fillStyle=i?'#00C8FF':'#FF5500';c.fill();c.strokeStyle='white';c.lineWidth=1;c.stroke();}}}
  c.textAlign='left';c.fillStyle='#253f34';c.font='bold '+13*d+'px system-ui';c.fillText('Room #'+site+' · '+(this.topMode?'Top · ':'3D · ')+(sprite?(this.compactSchematic?'Native part schematic':'Unplaced part models'):'Part voxels'),12*d,19*d);c.font=11*d+'px system-ui';c.fillText(this.following?'Following control marble · pinch to zoom':'Tap part to center · drag orbit · pinch to zoom',12*d,35*d);c.fillText((this.focused?'Focused portion · ':'')+(this.showRoutingSketch?(this.paintParts?'Dashed lines show logical links':this.compactSchematic?'Dashed lines: exact logical connections · not tracks':'Dashed lines: unbuilt routing'):'Unplaced parts only · L0 routing open'),12*d,h-10*d);const probe=visible.slice().reverse().find(f=>f.owners.some(id=>id.startsWith('piece/'))&&f.pp.every(([x,y])=>x>8&&x<w-8&&y>45&&y<h-12)&&Math.abs(f.pp.reduce((a,p,i)=>{const q=f.pp[(i+1)%f.pp.length];return a+p[0]*q[1]-q[0]*p[1];},0))>6);
  if(probe){const x=probe.pp.reduce((a,p)=>a+p[0],0)/probe.pp.length,y=probe.pp.reduce((a,p)=>a+p[1],0)/probe.pp.length,hit=this.hitAt(x,y);if(hit)canvas.dataset.pickProbe=JSON.stringify({x:x/w,y:y/h,owner:hit.owners[0]});}
  canvas.dataset.camera=JSON.stringify({yaw:this.yaw,pitch:this.pitch,zoom:this.zoom,focused:this.focused,top:this.topMode,following:this.following,target:this.target.toArray()});
  const controlPoint=this.controlMouth(state);canvas.dataset.controlPosition=JSON.stringify({site,id:controlPoint?.id,world:controlPoint?.point,screen:controlPoint?project(V(controlPoint.point)).slice(0,2):null,viewport:[w,h]});
  this.info.textContent=(this.compactSchematic?'Compact logical embedding · exact source-model parts and mouths, not a stock-fit assembly. ':'')+(this.selectedOwner?'Selected '+this.selectedOwner+' · ':'')+(voxels?numCells.toLocaleString()+' unique occupied cells, '+shared.toLocaleString()+' shared-owner cells marked rose · ':'Continuous geometry · ' )+(this.compactSchematic?'Native room · physical pose '+(1-state.bit)+' · internal q ':'Unplaced room model inventory · data ')+state.bit+' · control phase '+state.cPhase+' · helper phase '+state.hPhase+(event?' · '+event.part:'')+'. No provisional wire or track is rendered as a solid or occupied voxel. The room is NOT a connected stock assembly. The optional routing sketch has no geometry or collision meaning. Clearance, stock placement, orientation and physics remain open.';
 }
}

// Independent small reference assembly. This is the genuine four-lift
// counter fixture, NOT a fitted transport in the Marbly-8 floorplan.
export function drawLiftReference(canvas,n){
 const stack=modeledLiftStack(n),c=canvas.getContext('2d'),r=canvas.getBoundingClientRect(),d=Math.min(devicePixelRatio,1.5),w=Math.max(200,Math.round(r.width*d)),h=Math.max(150,Math.round(r.height*d));
 canvas.width=w;canvas.height=h;
 const yaw=-.35,pitch=.19,co=Math.cos(yaw),si=Math.sin(yaw),cp=Math.cos(pitch),sp=Math.sin(pitch);
 const map=v=>{const x=co*v.x-si*v.z,z=si*v.x+co*v.z;return [-x,-cp*v.y+sp*z,sp*v.y+cp*z];};
 const polys=stack.components.flatMap(part=>part.geometry.flatMap(b=>bodyPolys(b.shape,V(b.position),Q(b.rotation),b.color??'#8da59a',b.id)));
 const points=polys.flatMap(p=>p.v.map(map)),minX=Math.min(...points.map(p=>p[0])),maxX=Math.max(...points.map(p=>p[0])),minY=Math.min(...points.map(p=>p[1])),maxY=Math.max(...points.map(p=>p[1])),scale=Math.min((w-32*d)/(maxX-minX),(h-38*d)/(maxY-minY));
 const project=v=>{const [x,y,z]=map(v);return [w/2+(x-(minX+maxX)/2)*scale,h/2+(y-(minY+maxY)/2)*scale,z];};
 c.fillStyle='#F4F3EF';c.fillRect(0,0,w,h);
 const sorted=polys.map(p=>({pp:p.v.map(project),color:faceColor(p)})).sort((a,b)=>a.pp.reduce((k,p)=>k+p[2],0)/a.pp.length-b.pp.reduce((k,p)=>k+p[2],0)/b.pp.length);
 for(const p of sorted){c.beginPath();p.pp.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.closePath();c.fillStyle=p.color;c.fill();}
 c.font='bold '+12*d+'px system-ui';c.fillStyle='#253f34';c.fillText(n+' separate lift'+(n===1?'':'s')+' · '+stack.wires.length+' exact modeled joins',12*d,19*d);
 canvas.dataset.stageCount=String(n);return stack;
}
