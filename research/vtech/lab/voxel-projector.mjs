// Sparse geometric voxelization of oriented boxes, NOT a layout generator.
// Each unit cell intersects an existing source solid. Air has no entry.
// Coordinates are integer lattice cells; collision/stock fit is separate.
// A membership test uses SAT via Three's OBB. Split long boxes along their
// longest axis to keep the candidate search near the solid, not the huge AABB.
import * as THREE from 'three';
import {OBB} from 'three/addons/math/OBB.js';
const EPS=1e-7;
export const cellKey=(x,y,z)=>x+','+y+','+z;
function sourceBox(f){
 // boxPolys emits 6 faces with fixed vertex ordering. Recover the transformed
 // box from the four genuine orthogonal corners, not an arbitrary AABB.
 const v=f[0].v[0],axes=[f[0].v[3].clone().sub(v),f[0].v[1].clone().sub(v),f[1].v[0].clone().sub(v)],sizes=axes.map(a=>a.length());
 if(sizes.some(s=>s<=EPS))return null;
 const center=v.clone();for(const a of axes)center.addScaledVector(a,.5);
 const u=axes.map(a=>a.normalize()),rotation=new THREE.Matrix3().set(u[0].x,u[1].x,u[2].x,u[0].y,u[1].y,u[2].y,u[0].z,u[1].z,u[2].z);
 return {center,u,sizes,rotation,color:f[0].color};
}
function raster(box,cells){
 const {center,u,sizes,rotation,color}=box,axis=sizes.indexOf(Math.max(...sizes)),n=Math.max(1,Math.ceil(sizes[axis]/2)),step=sizes[axis]/n;
 const half=sizes.map((s,i)=>(i===axis?step:s)*.5),ext=[0,1,2].map(i=>u.reduce((sum,a,j)=>sum+Math.abs(a.getComponent(i))*half[j],0));
 const voxel=new THREE.Box3(),min=new THREE.Vector3(),max=new THREE.Vector3();
 for(let q=0;q<n;q++){
  const c=center.clone().addScaledVector(u[axis],-sizes[axis]/2+(q+.5)*step),obb=new OBB(c,new THREE.Vector3(...half),rotation);
  const lo=ext.map((e,i)=>Math.floor(c.getComponent(i)-e+EPS)),hi=ext.map((e,i)=>Math.ceil(c.getComponent(i)+e-EPS)-1);
  for(let x=lo[0];x<=hi[0];x++)for(let y=lo[1];y<=hi[1];y++)for(let z=lo[2];z<=hi[2];z++){
   const key=cellKey(x,y,z);if(cells.has(key))continue;min.set(x+EPS,y+EPS,z+EPS);max.set(x+1-EPS,y+1-EPS,z+1-EPS);voxel.set(min,max);
   if(obb.intersectsBox3(voxel))cells.set(key,{x,y,z,color});
  }
 }
}
export function voxelizeBoxFaces(polys){
 if(polys.length%6)throw Error('Geometry must be a sequence of complete box faces');
 const result=new Map();for(let i=0;i<polys.length;i+=6){const b=sourceBox(polys.slice(i,i+6));if(b)raster(b,result);}return result;
}
// Only exposed surfaces. Greedy rectangles merge coplanar identical occupied
// voxel faces for overview; detailed mode retains the actual unit cube faces.
const steps=[[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]];
function quad(axis,sign,plane,u,v,w,h,color,owners){
 const o=[0,1,2].filter(a=>a!==axis),xyz=(a,b)=>{const p=[0,0,0];p[axis]=plane;p[o[0]]=a;p[o[1]]=b;return new THREE.Vector3(...p);};
 return {v:[xyz(u,v),xyz(u+w,v),xyz(u+w,v+h),xyz(u,v+h)],color,voxel:true,owners};
}
export function voxelSurface(cells,{merge=true}={}){
 const groups=new Map(),out=[];
 for(const c of cells.values()){
  const p=[c.x,c.y,c.z];for(let i=0;i<6;i++){
   const d=steps[i],q=p.map((t,j)=>t+d[j]);if(cells.has(cellKey(...q)))continue;
   const axis=i>>1,sign=i%2===0?1:-1,plane=p[axis]+(sign===1?1:0),other=[0,1,2].filter(j=>j!==axis),u=p[other[0]],v=p[other[1]];
   if(!merge){out.push(quad(axis,sign,plane,u,v,1,1,c.color,c.owners));continue;}
   const k=[axis,sign,plane,c.color,(c.owners??[]).join('|')].join('/');let g=groups.get(k);if(!g){g={axis,sign,plane,color:c.color,owners:c.owners,rows:new Map()};groups.set(k,g);}g.rows.set(u+','+v,[u,v]);
  }
 }
 if(merge)for(const g of groups.values()){
  const cells=g.rows;for(const [key,[u,v]] of cells){if(!cells.has(key))continue;let w=1,h=1;while(cells.has((u+w)+','+v))w++;
   outer:while(true){for(let x=0;x<w;x++)if(!cells.has((u+x)+','+(v+h)))break outer;h++;}
   for(let x=0;x<w;x++)for(let y=0;y<h;y++)cells.delete((u+x)+','+(v+y));
   out.push(quad(g.axis,g.sign,g.plane,u,v,w,h,g.color,g.owners));
  }
 }
 return out;
}
// One sparse cell record, with exact model-owner provenance. If two different
// model components occupy the same cell, expose that fact instead of drawing
// two overlapping cubes or silently declaring physical clearance.
export function indexVoxelOwners(records){
 const cells=new Map();
 for(const {id,cells:owned} of records)for(const [key,v] of owned){
  const old=cells.get(key);
  if(!old){cells.set(key,{...v,owners:[id]});continue;}
  if(!old.owners.includes(id)){old.owners.push(id);old.color='#D65D66';}
 }
 let shared=0;for(const v of cells.values())if(v.owners.length>1)shared++;
 return {cells,shared};
}
