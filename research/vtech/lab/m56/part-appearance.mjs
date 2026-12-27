// Display-only reconstruction from the same modeled parts and coordinates.
// The visual shell never adds a Rapier collider or certifies a stock fit.
import * as THREE from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {colors} from './catalog.mjs';
const v=p=>new THREE.Vector3(...p), Y=new THREE.Vector3(0,1,0);
function orientation(s){
 const q=new THREE.Quaternion();
 if(s.rotation)q.setFromAxisAngle(Y,s.rotation[0]).multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),s.rotation[1]));
 else q.setFromAxisAngle(new THREE.Vector3(0,0,1),s.rot||0);
 return q;
}
const mat=(color,options={})=>new THREE.MeshStandardMaterial({color,roughness:.26,metalness:.03,...options});
function box(size,m,r=.035){
 const [x,y,z]=size;
 const g=new RoundedBoxGeometry(x,y,z,1,Math.min(r,x/3,y/3,z/3));
 return new THREE.Mesh(g,m);
}
function block(g,size,pos,m,r){const o=box(size,m,r);o.position.set(...pos);g.add(o);return o;}
const recolor=(color,soft)=>soft?new THREE.Color(color).lerp(new THREE.Color('#f4f3ef'),.20):color;
// Derived from the archived B01 source silhouette used in the existing UMC lab.
// An arched hollow body, seam, connector tabs and molded corner pillars.
function support(s){
 const g=new THREE.Group(),m=mat(recolor(colors[s.color],false));
 const arch=new THREE.Shape();
 arch.moveTo(-.45,-.43);arch.lineTo(-.29,-.43);
 arch.absarc(0,-.43,.29,Math.PI,0,true);
 arch.lineTo(.45,-.43);arch.lineTo(.45,.35);arch.lineTo(.36,.35);
 arch.lineTo(.36,.45);arch.lineTo(-.36,.45);arch.lineTo(-.36,.35);arch.lineTo(-.45,.35);arch.closePath();
 const geo=new THREE.ExtrudeGeometry(arch,{depth:.09,bevelEnabled:false,steps:1,curveSegments:7});
 geo.translate(0,0,-.045);
 for(let k=0;k<4;k++){const a=k*Math.PI/2,o=new THREE.Mesh(geo,m);o.rotation.y=a;o.position.set(Math.sin(a)*.39,0,Math.cos(a)*.39);g.add(o)}
 for(const x of [-.35,.35])for(const z of [-.35,.35]){
  block(g,[.14,.84,.14],[x,0,z],m,.025);block(g,[.15,.10,.15],[x,.47,z],m,.018);
 }
 // Top U socket remains visibly open, not a solid block.
 for(const z of [-.33,.33])block(g,[.75,.10,.13],[0,.43,z],m);
 for(const z of [-.46,.46])block(g,[.34,.18,.12],[0,-.1,z],m);
 g.scale.y=s.height||1;return g;
}
function baseTile(s){
 const g=new THREE.Group(),m=mat('#a5a8aa');
 // P01 lattice: an open square, cross-shaped edge clips, not a solid floor.
 for(const d of [-1,1]){
  block(g,[.95,.12,.18],[0,0,d*.38],m,.025);
  block(g,[.18,.12,.95],[d*.38,0,0],m,.025);
 }
 for(const x of [-.47,.47])for(const z of [-.16,.16])block(g,[.12,.095,.12],[x,0,z],m,.018);
 return g;
}
function clip(s){
 const g=new THREE.Group(),m=mat(colors.yellow),[x,y,z]=s.size;
 // Open end clip, stock-inspired silhouette; hidden snap/contact geometry
 // is deliberately not inferred as collision geometry.
 for(const k of [-1,1]){
  block(g,[x,.075,z],[0,k*(y/2-.0375),0],m,.023);
  block(g,[x,y,.075],[0,0,k*(z/2-.0375)],m,.023);
 }
 block(g,[.08,.12,z*.62],[x/2,.02,0],m,.016);
 return g;
}
function ordinaryBox(s){
 const m=mat(colors[s.color]||'#a9adb0');
 return box(s.size,m);
}
function position(o,s){o.position.set(...s.p);o.quaternion.copy(orientation(s));return o;}
function isChannel(s){return /\/(floor|wall)\d/.test(s.id)}
// Smooth-looking single trough shell from each exact segmented centerline.
// This is a display skin: the collision toggle exposes the original boxes.
function channelShell(floors,walls){
 const sections=[];
 for(const s of floors){
  const q=orientation(s),d=new THREE.Vector3(1,0,0).applyQuaternion(q);
  const end=d.clone().multiplyScalar((s.size[0]-.025)/2);
  const mid=v(s.p);mid.y+=s.size[1]/2;
  if(!sections.length)sections.push(mid.clone().sub(end));
  sections.push(mid.clone().add(end));
 }
 const w=floors[0].size[2]/2,h=walls[0]?.size[1]||.23,t=floors[0].size[1],lip=.045;
 // Closed U cross section: inner walls, floor and outer molded underside.
 const profile=[[-w-lip,h],[-w,h],[-w,0],[w,0],[w,h],[w+lip,h],[w+lip,-t],[-w-lip,-t]];
 const vertices=[],indices=[];
 for(let i=0;i<sections.length;i++){
  const a=sections[Math.max(0,i-1)],b=sections[Math.min(sections.length-1,i+1)];
  const d=b.clone().sub(a);d.y=0;d.normalize();
  const n=new THREE.Vector3(-d.z,0,d.x);
  for(const [z,y] of profile){const p=sections[i].clone().addScaledVector(n,z);p.y+=y;vertices.push(p.x,p.y,p.z)}
 }
 for(let i=0;i<sections.length-1;i++)for(let j=0;j<profile.length;j++){
  const a=i*8+j,b=i*8+(j+1)%8,c=b+8,d=a+8;
  indices.push(a,b,c,a,c,d);
 }
 const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.Float32BufferAttribute(vertices,3));geo.setIndex(indices);geo.computeVertexNormals();
 const m=mat(colors[floors[0].color]||'#92969a',{side:THREE.DoubleSide});
 return new THREE.Mesh(geo,m);
}
export function buildPartViews(shapes){
 const parts=new THREE.Group(),collision=new THREE.Group(),channels=new Map();
 for(const s of shapes){
  if(s.id==='test-bench floor')continue;
  if(s.physical){
   const c=new THREE.Mesh(new THREE.BoxGeometry(...s.size),mat(colors[s.color]||'#a9adb0'));
   collision.add(position(c,s));
  }
  if(isChannel(s)){
   const k=s.id.split(/\/(?:floor|wall)\d/)[0];
   if(!channels.has(k))channels.set(k,{floors:[],walls:[]});
   channels.get(k)[/\/floor\d/.test(s.id)?'floors':'walls'].push(s);continue;
  }
  const o=s.kind==='support'?support(s):s.kind==='base'?baseTile(s):s.id.includes('mounting clip')?clip(s):ordinaryBox(s);
  parts.add(position(o,s));
 }
 for(const {floors,walls} of channels.values())if(floors.length)parts.add(channelShell(floors,walls));
 parts.name='stock-inspired display';collision.name='original physical colliders';collision.visible=false;
 return {parts,collision};
}
