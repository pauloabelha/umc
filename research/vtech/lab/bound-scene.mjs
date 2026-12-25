// Single-source renderer geometry. Both output modes are derived from the
// SAME placed BoundAssembly scene records and current state; no layout here.
import * as THREE from 'three';
import {voxelizeBoxFaces,indexVoxelOwners,cellKey,voxelSurface} from './voxel-projector.mjs';
const faces=[[0,2,3,1],[4,5,7,6],[0,1,5,4],[2,6,7,3],[0,4,6,2],[1,3,7,5]];
const V=a=>new THREE.Vector3(...a),Q=a=>new THREE.Quaternion(...a);
const boxes=(shape,pos,rot,color)=>{
 if(shape.kind!=='box')throw Error('Not a box');
 const verts=Array.from({length:8},(_,i)=>V(shape.size.map((s,j)=>s*((i>>j)&1?.5:-.5))).applyQuaternion(rot).add(pos));
 return faces.map(f=>({v:f.map(i=>verts[i]),color}));
};
function describeShape(shape,pos,rot,color,acc){
 if(shape.kind==='compound'){
  for(const p of shape.children)describeShape(p.shape,V(p.position).applyQuaternion(rot).add(pos),rot.clone().multiply(Q(p.rotation)),color,acc);
 }else if(shape.kind==='box'){acc.boxes.push(...boxes(shape,pos,rot,color));}
 else if(shape.kind==='trimesh'){
  const v=[];for(let i=0;i<shape.vertices.length;i+=3)v.push(V(shape.vertices.slice(i,i+3)).applyQuaternion(rot).add(pos));
  for(let i=0;i<shape.indices.length;i+=3)acc.triangles.push({v:shape.indices.slice(i,i+3).map(j=>v[j]),color});
 }else throw Error('Unsupported actual model shape '+shape.kind);
}
function meshCells(triangles){
 const result=new Map(),tri=new THREE.Triangle(),box=new THREE.Box3(),eps=1e-9;
 for(const p of triangles){
  tri.set(...p.v);const b=new THREE.Box3().setFromPoints(p.v);
  const min=b.min.toArray().map(x=>Math.floor(x-eps)),max=b.max.toArray().map(x=>Math.floor(x+eps));
  for(let x=min[0];x<=max[0];x++)for(let y=min[1];y<=max[1];y++)for(let z=min[2];z<=max[2];z++){
   const k=cellKey(x,y,z);if(result.has(k))continue;
   box.min.set(x,y,z);box.max.set(x+1,y+1,z+1);
   if(box.intersectsTriangle(tri))result.set(k,{x,y,z,color:p.color});
  }
 }
 return result;
}
export function partProjection(part,{unit=.06}={}){
 if(!Number.isFinite(unit)||unit<=0)throw Error('Invalid display unit');
 const acc={boxes:[],triangles:[]};
 // Boxes and the actual channel trimeshes remain distinct in the source.
 for(const b of part.geometry)describeShape(b.shape,V(b.position),Q(b.rotation),b.color??'#9aaea3',acc);
 for(const p of [...acc.boxes,...acc.triangles])p.v=p.v.map(v=>v.clone().divideScalar(unit));
 if(!acc.boxes.length&&!acc.triangles.length)throw Error('No renderable model for '+part.id);
 const cells=voxelizeBoxFaces(acc.boxes);
 for(const [k,c] of meshCells(acc.triangles))if(!cells.has(k))cells.set(k,c);
 if(!cells.size)throw Error('No occupied geometry cells for '+part.id);
 return {id:part.id,parts:[...acc.boxes,...acc.triangles].map(p=>({...p,owners:[part.id]})),cells};
}
export function projectBoundScene(assembly,options){
 const records=assembly.scene().map(p=>partProjection(p,options));
 const {cells,shared}=indexVoxelOwners(records);
 // All cells have real geometry owner(s). Shared coarse voxels are not
 // physical-collision verdicts; preserve all owners and report them.
 return {partIds:records.map(r=>r.id),modelFaces:records.flatMap(r=>r.parts),latticeFaces:voxelSurface(cells),
  occupied:cells.size,shared,records};
}
