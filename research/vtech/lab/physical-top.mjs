import * as THREE from 'three';
import {OBB} from 'three/addons/math/OBB.js';
import {PITCH,colors} from './catalog.mjs';
// Exact box/cell intersection for the modeled collider boxes, NOT a
// manufacturer-certified stock occupancy model. Decorative shells excluded.
const key=(x,y,z)=>x+','+y+','+z;
function partId(id){if(id.startsWith('M-18/'))return 'M-18 barrel';if(id.startsWith('M-56/'))return 'M-56 zipline';if(id.startsWith('M-07'))return 'M-07 receiver';return id.replace(/\/(?:floor\d+|wall\d+(?:\/-?\d+)?|rim\s*\d+(?:\/-?\d+)?)$/,'');}
function localQ(s){const [yaw,roll]=s.rotation??[0,s.rot??0],a=yaw/2,b=roll/2;return new THREE.Quaternion(Math.sin(a)*Math.sin(b),Math.sin(a)*Math.cos(b),Math.cos(a)*Math.sin(b),Math.cos(a)*Math.cos(b));}
function worldBox(s){
 const pos=new THREE.Vector3(...s.p),q=localQ(s);if(s.body){const a=s.body.translation(),b=s.body.rotation(),r=new THREE.Quaternion(b.x,b.y,b.z,b.w);pos.applyQuaternion(r).add(new THREE.Vector3(a.x/PITCH,a.y/PITCH,a.z/PITCH));q.premultiply(r);}
 const size=new THREE.Vector3(...s.size),obb=new OBB(new THREE.Vector3(),size.clone().multiplyScalar(.5),new THREE.Matrix3());
 const matrix=new THREE.Matrix4().compose(pos,q,new THREE.Vector3(1,1,1));obb.applyMatrix4(matrix);
 const range=new THREE.Box3().setFromPoints(Array.from({length:8},(_,i)=>new THREE.Vector3(...s.size.map((v,j)=>v*.5*((i>>j)&1?1:-1))).applyMatrix4(matrix)));
 return {obb,range};
}
function addShape(map,s){const {obb,range}=worldBox(s),owner=partId(s.id),color=colors[s.color]??'#87988c';
 for(let x=Math.floor(range.min.x);x<=Math.floor(range.max.x);x++)for(let y=Math.floor(range.min.y);y<=Math.floor(range.max.y);y++)for(let z=Math.floor(range.min.z);z<=Math.floor(range.max.z);z++){
  if(!obb.intersectsBox3(new THREE.Box3(new THREE.Vector3(x,y,z),new THREE.Vector3(x+1,y+1,z+1))))continue;
  const k=key(x,y,z);if(!map.has(k))map.set(k,new Map());map.get(k).set(owner,color);
 }}
export class PhysicalTop {
 constructor(canvas,readout){this.canvas=canvas;this.readout=readout;this.last=-Infinity;}
 setLab(lab){this.lab=lab;this.fixed=new Map();this.dynamic=lab.shapes.filter(s=>s.physical!==false&&s.size&&s.body&&s.id!=='test-bench floor');
  for(const s of lab.shapes)if(s.physical!==false&&s.size&&!s.body&&s.id!=='test-bench floor')addShape(this.fixed,s);
  this.last=-Infinity;this.draw(0);}
 draw(now){if(!this.lab||now-this.last<100)return;this.last=now;const ctx=this.canvas.getContext('2d'),w=this.canvas.width,scale=w/13;
  const balls=this.lab.balls.map(b=>{const p=b.body.translation();return {material:b.material,cell:[p.x,p.y,p.z].map(v=>Math.floor(v/PITCH))}});
  const [cx,y,cz]=balls.at(-1)?.cell??[0,2,0],dynamic=new Map();for(const s of this.dynamic)addShape(dynamic,s);
  const owners=(x,z)=>{const k=key(x,y,z);return new Map([...(this.fixed.get(k)??[]),...(dynamic.get(k)??[])]);};
  ctx.clearRect(0,0,w,w);ctx.fillStyle='#f6f5ed';ctx.fillRect(0,0,w,w);
  for(let i=0;i<13;i++)for(let j=0;j<13;j++){const x=cx+i-6,z=cz+j-6,os=owners(x,z),color=os.values().next().value;ctx.fillStyle=color??'#fffdf7';ctx.fillRect(i*scale+1,j*scale+1,scale-2,scale-2);if(os.size>1){ctx.strokeStyle='#655a72';ctx.lineWidth=1.5;ctx.strokeRect(i*scale+1,j*scale+1,scale-2,scale-2);}}
  for(const ball of balls){if(ball.cell[1]!==y)continue;const i=ball.cell[0]-cx+6,j=ball.cell[2]-cz+6;if(i<0||i>=13||j<0||j>=13)continue;ctx.strokeStyle='#d77d27';ctx.lineWidth=3;ctx.strokeRect(i*scale+1,j*scale+1,scale-2,scale-2);ctx.beginPath();ctx.arc((i+.5)*scale,(j+.5)*scale,scale*.24,0,2*Math.PI);ctx.fillStyle=ball.material==='metal'?'#1fa6d1':'#e93442';ctx.fill();ctx.strokeStyle='#fff';ctx.lineWidth=1;ctx.stroke();}
  const owner=[...owners(cx,cz).keys()];this.readout.textContent=balls.length?'Marble centre cell ('+[cx,y,cz].join(', ')+') · modeled collider leaves intersecting cell: '+(owner.join(', ')||'none (air / clearance)'):'Elevation '+y+' · waiting for input'; 
 }
}
