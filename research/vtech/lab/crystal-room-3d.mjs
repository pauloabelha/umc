// Orbitable software 3-D renderer: one actual 3-D manifest, no WebGL required,
// no physics engine. Camera projection is independent of semantic execution.
// Room ports/routing are conditional, not a stock-fit or support certificate.
import * as THREE from 'three';
import {elaborateRoom,nativeEventPath,canonicalRoomPosition} from './room-topology.mjs';
import {ferry} from '../../../src/components/ferry.js';
import {tGateMechanism} from '../../../src/components/t-gate-mechanism.js';
import {mergeTrack} from '../../../src/components/merge-track.js';
import {voxelizeBoxFaces,voxelSurface,indexVoxelOwners} from './voxel-projector.mjs';
const V=x=>new THREE.Vector3(...x),Q=x=>new THREE.Quaternion(...x);
const faces=[[0,2,3,1],[4,5,7,6],[0,1,5,4],[2,6,7,3],[0,4,6,2],[1,3,7,5]];
const roleColor={'barrel':'#8dc92f','sorter':'#f3c22b','phase lever':'#2563EB','data lever':'#2563EB','merge':'#258bd6','boundary exit':'#9aaea3','boundary inlet':'#9aaea3'};
const runColor={'powered-up':'#3730A3','descending-ramp':'#d85044','gravity-down':'#258bd6'};
function boxPolys(p,size,color,rotation=new THREE.Quaternion(),tag=null){
 const center=V(p),verts=Array.from({length:8},(_,i)=>new THREE.Vector3(...size.map((s,j)=>s*(i>>j&1?.5:-.5))).applyQuaternion(rotation).add(center));
 return faces.map(f=>({v:f.map(i=>verts[i]),color,tag}));
}
function bodyPolys(shape,pos,rot,color,tag){
 if(shape.kind==='compound')return shape.children.flatMap(c=>bodyPolys(c.shape,V(c.position).applyQuaternion(rot).add(pos),rot.clone().multiply(Q(c.rotation)),color,tag));
 if(shape.kind==='box')return boxPolys(pos.toArray(),shape.size,color,rot,tag);
 return [];
}
function bodyModel(bodies,{override=null,scale=1/.06}={}){
 const polys=bodies.flatMap(b=>bodyPolys(b.shape,V(b.position),Q(b.rotation),override??b.color??'#8da59a',b.id));
 const bounds=new THREE.Box3().setFromPoints(polys.flatMap(p=>p.v)),center=bounds.getCenter(new THREE.Vector3());
 // Reference-origin conversion, explicitly retain model geometry proportions.
 const base=new THREE.Vector3(center.x,bounds.min.y,center.z);
 for(const p of polys)p.v=p.v.map(v=>v.clone().sub(base).multiplyScalar(scale));return polys;
}
const copyAt=(polys,anchor)=>polys.map(p=>({...p,v:p.v.map(v=>v.clone().add(V(anchor)))}));
function makeLever(bit){const s=tGateMechanism('lever',{initialState:bit?'right':'left'});return bodyModel(s.bodies.map(b=>b.stateVisual?{...b,rotation:new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),bit?.4:-.4).toArray()}:b),{override:'#8dc92f'});}
const lever=[makeLever(0),makeLever(1)];
const wheel=bodyModel(ferry().physical('M09').bodies);
const merger=bodyModel(mergeTrack().physical('merge').bodies);
function barProfile(){
 const profile=[[-1.25,.32,.35],[-.72,.17,.43],[-.15,.02,.51],[.45,-.10,.58],[.86,-.11,.58],[1.10,.01,.50],[1.21,.16,.36]],p=[];
 for(let i=0;i<profile.length-1;i++){
  const [x,y,w]=profile[i],[X,Y,W]=profile[i+1],a=Math.atan2(Y-y,X-x),L=Math.hypot(X-x,Y-y),q=new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),a);
  p.push(...boxPolys([(x+X)/2,(y+Y)/2+.3,0],[L+.016,.07,w+W],'#8dc92f',q));
  for(const side of [-1,1])p.push(...boxPolys([(x+X)/2,(y+Y)/2+.5,side*(w+W)/2],[L+.025,.34,.07],'#8dc92f',q));
 }
 p.push(...boxPolys([0,.1,0],[.7,.2,.6],'#f3c22b'));return p;
}
const barrel=barProfile();
function sortProfile(){const q=new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),-.20),p=boxPolys([0,.55,0],[2,.12,.38],'#f3c22b',q);for(const z of [-.21,.21])p.push(...boxPolys([0,.68,z],[2,.14,.07],'#f3c22b',q));for(const x of [-1,1])p.push(...boxPolys([x,.32,0],[.3,.34,.44],'#f3c22b'));return p;}
const sorter=sortProfile();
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
export class RoomAssembly3D {
 constructor(canvas,info){
  this.canvas=canvas;this.info=info;this.layout=elaborateRoom();this.enabled=false;this.data=null;
  this.yaw=.52;this.pitch=.39;this.zoom=1;this.pan=[0,0];this.target=V([this.layout.bounds[0]/2,this.layout.bounds[1]*.40,this.layout.bounds[2]/2]);this.focused=false;
  this.pointers=new Map();this.lastPinch=null;this.topMode=false;
  this.staticRuns=this.layout.routes.map(r=>({id:r.id,groups:[...r.segments.map((s,i)=>group('route/'+r.id+'/segment/'+i,routeGeometry(s))),group('route/'+r.id+'/lift-model',copyAt(wheel,r.segments[0].from))]}));
  this.staticPieces=this.layout.pieces.map(p=>({p,variants:[0,1].map(bit=>{const boundary=p.role.startsWith('boundary'),col=roleColor[p.role]??'#87998f',model=p.id==='B'?barrel:['X','S0','S1'].includes(p.id)?sorter:p.role.includes('lever')?lever[bit]:p.role==='merge'?merger:null,a=p.anchor;
  return group('piece/'+p.id,model?copyAt(model,a):boxPolys([a[0],.8,a[2]],[boundary?1.4:2.5,1.6,boundary?1.4:2.5],col));})}));

  this.installControls();
 }
 installControls(){const c=this.canvas;c.addEventListener('wheel',e=>{if(!this.enabled)return;e.preventDefault();this.changeZoom(Math.exp(-e.deltaY*.002));},{passive:false});
  c.addEventListener('pointerdown',e=>{if(!this.enabled)return;c.setPointerCapture(e.pointerId);this.pointers.set(e.pointerId,[e.clientX,e.clientY]);if(this.pointers.size===2)this.lastPinch=this.pinch();});
  c.addEventListener('pointermove',e=>{if(!this.enabled||!this.pointers.has(e.pointerId))return;const old=this.pointers.get(e.pointerId);this.pointers.set(e.pointerId,[e.clientX,e.clientY]);if(this.pointers.size===2){const p=this.pinch();if(this.lastPinch&&this.lastPinch.d>1){this.zoom=Math.max(.35,Math.min(120,this.zoom*p.d/this.lastPinch.d));this.pan[0]+=p.x-this.lastPinch.x;this.pan[1]+=p.y-this.lastPinch.y;}this.lastPinch=p;}else{if(e.shiftKey||this.topMode){this.pan[0]+=e.clientX-old[0];this.pan[1]+=e.clientY-old[1];}else{this.yaw+=(e.clientX-old[0])*.008;this.pitch=Math.max(-1.35,Math.min(1.35,this.pitch+(e.clientY-old[1])*.008));}}this.draw();});
  const release=e=>{this.pointers.delete(e.pointerId);this.lastPinch=null;};c.addEventListener('pointerup',release);c.addEventListener('pointercancel',release);c.addEventListener('dblclick',()=>{if(this.enabled)this.focus();});
 }
 pinch(){const [a,b]=[...this.pointers.values()];return {d:Math.hypot(a[0]-b[0],a[1]-b[1]),x:(a[0]+b[0])/2,y:(a[1]+b[1])/2};}
 changeZoom(f){this.zoom=Math.max(.35,Math.min(120,this.zoom*f));this.draw();}
 reset(){this.yaw=.52;this.pitch=.39;this.zoom=1;this.pan=[0,0];this.target=V([this.layout.bounds[0]/2,this.layout.bounds[1]*.40,this.layout.bounds[2]/2]);this.focused=false;this.draw();}
 focus(){if(!this.data)return;const {state,event}=this.data,id=event?canonicalRoomPosition(event.before[event.who==='helper'?'helper':'control'],event.who==='helper'?'helper':'control'):canonicalRoomPosition(state.control,'control'),p=this.layout.pieces.find(p=>p.id===id)??this.layout.pieces[0];this.target=V(p.anchor).add(new THREE.Vector3(0,1,0));this.zoom=38;this.pan=[0,0];this.pitch=.44;this.focused=true;this.draw();}
 update(site,state,event,sprite,top=false){this.topMode=top;this.data={site,state,event,sprite};this.draw();}
 draw(){
  if(!this.enabled||!this.data)return;
  const {site,state,event,sprite}=this.data,L=this.layout,canvas=this.canvas,c=canvas.getContext('2d'),rect=canvas.getBoundingClientRect(),d=Math.min(devicePixelRatio,1.5),w=Math.max(200,Math.round(rect.width*d)),h=Math.max(200,Math.round(rect.height*d));if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h;}
  const fit=Math.min(w/(L.bounds[0]+L.bounds[2]+20),h/(L.bounds[1]+20)),scale=fit*this.zoom;
  const yaw=this.topMode?0:this.yaw,pitch=this.topMode?Math.PI/2:this.pitch;const cs=Math.cos(yaw),sn=Math.sin(yaw),cp=Math.cos(pitch),sp=Math.sin(pitch);
  const project=v=>{const x=v.x-this.target.x,y=v.y-this.target.y,z=v.z-this.target.z,X=cs*x-sn*z,Z=sn*x+cs*z;return [w/2+X*scale+this.pan[0]*d,h/2-(cp*y-sp*Z)*scale+this.pan[1]*d,sp*y+cp*Z];};
  const active=event?new Set(nativeEventPath(L,event)):new Set(),polys=[],labels=[],control=canonicalRoomPosition(state.control,'control'),helper=canonicalRoomPosition(state.helper,'helper');
  c.fillStyle='#F4F3EF';c.fillRect(0,0,w,h);
  // Empty space is not a geometry instance. No solid datum plate or fake
  // support bases are added; only the existing modeled leaf/run solids.
  const manifest=[],voxelRecords=[],opacities=new Map(),voxels=!sprite,detail=this.zoom>7;let numCells=0,shared=0;
  const add=(record,opacity=1)=>{manifest.push(record.id);opacities.set(record.id,opacity);if(voxels){if(!record.cells)record.cells=voxelizeBoxFaces(record.polys);voxelRecords.push(record);return;}for(const p of record.polys)polys.push({...p,opacity});};
  for(const run of this.staticRuns){const a=active.has(run.id),r=L.routes[run.id],near=Math.abs(r.segments[0].from[0]-this.target.x)<12||Math.abs(r.segments.at(-1).to[0]-this.target.x)<12;if(!this.focused||near)for(const [i,g] of run.groups.entries())add(g,a?1:(i===run.groups.length-1?.85:this.focused?.13:.28));}
  for(const {p,variants} of this.staticPieces){const bit=p.id==='D'?state.bit:p.id==='C'?state.cPhase:p.id==='H'?state.hPhase:0,a=p.anchor;
   add(variants[bit]);
   labels.push({p:project(V(a).add(new THREE.Vector3(0,2.3,0))),text:p.id,control:p.id===control,helper:p.id===helper});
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

  const visible=[];for(const p of polys){const pp=p.v.map(project);if(pp.every(v=>v[0]<-10)||pp.every(v=>v[0]>w+10)||pp.every(v=>v[1]<-10)||pp.every(v=>v[1]>h+10))continue;const depth=pp.reduce((a,v)=>a+v[2],0)/pp.length;visible.push({pp,depth,color:faceColor(p),opacity:p.opacity??1,voxel:p.voxel??false});}
  visible.sort((a,b)=>a.depth-b.depth);
  for(const p of visible){c.globalAlpha=p.opacity;c.beginPath();p.pp.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.closePath();c.fillStyle=p.color;c.fill();if(this.zoom>7){c.strokeStyle=p.voxel?'rgba(31,45,37,.27)':'rgba(32,45,38,.13)';c.lineWidth=p.voxel?.65:.45;c.stroke();}}
  c.globalAlpha=1;c.font=11*d+'px system-ui';c.textAlign='center';
  for(const p of labels){const [x,y]=p.p;if(x<0||x>w||y<0||y>h)continue;c.fillStyle='#253f34';c.fillText(p.text,x,y-4);if(p.control||p.helper){for(const [i,on] of [p.control,p.helper].entries())if(on){const hx=x+(i?1:-1)*5*d,hy=y-13*d,g=c.createRadialGradient(hx,hy,2*d,hx,hy,18*d),rgb=i?'0,200,255':'255,85,0';g.addColorStop(0,'rgba('+rgb+',.55)');g.addColorStop(.35,'rgba('+rgb+',.23)');g.addColorStop(1,'rgba('+rgb+',0)');c.fillStyle=g;c.fillRect(hx-18*d,hy-18*d,36*d,36*d);c.beginPath();c.arc(hx,hy,5*d,0,Math.PI*2);c.fillStyle=i?'#00C8FF':'#FF5500';c.fill();c.strokeStyle='white';c.lineWidth=1;c.stroke();}}}
  c.textAlign='left';c.fillStyle='#253f34';c.font='bold '+13*d+'px system-ui';c.fillText('Room #'+site+' · '+(this.topMode?'Top · ':'3D · ')+(sprite?'VTech models':'Geometry voxels'),12*d,19*d);c.font=11*d+'px system-ui';c.fillText('Drag to orbit · pinch or + / − to zoom · Focus to inspect',12*d,35*d);c.fillText((this.focused?'Focused portion · ':'')+'Conditional transport; stock fit open',12*d,h-10*d);canvas.dataset.camera=JSON.stringify({yaw:this.yaw,pitch:this.pitch,zoom:this.zoom,focused:this.focused,top:this.topMode});
  this.info.textContent=(voxels?numCells.toLocaleString()+' unique occupied cells, '+shared.toLocaleString()+' shared-owner cells marked rose · ':'Continuous geometry · ' )+'Same connected room manifest · data '+state.bit+' · control phase '+state.cPhase+' · helper phase '+state.hPhase+(event?' · '+event.part:'')+'. Every voxel derives from the same source solid. Approximate VTech geometry; transport runs and stock fit remain conditional. No physics.';
 }
}
