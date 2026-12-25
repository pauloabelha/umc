import assert from 'node:assert/strict';
import * as T from 'three';
import {OBB} from 'three/addons/math/OBB.js';
import {voxelizeBoxFaces,voxelSurface,cellKey,indexVoxelOwners} from './voxel-projector.mjs';
const faces=[[0,2,3,1],[4,5,7,6],[0,1,5,4],[2,6,7,3],[0,4,6,2],[1,3,7,5]];
function box(p,s,q=new T.Quaternion()){const v=Array.from({length:8},(_,i)=>new T.Vector3(...s.map((x,j)=>x*((i>>j&1)?.5:-.5))).applyQuaternion(q).add(new T.Vector3(...p)));return faces.map(f=>({v:f.map(i=>v[i]),color:'#f3c22b'}));}
const a=voxelizeBoxFaces(box([1,1,1],[2,2,2]));assert.equal(a.size,8);assert.ok(!a.has('2,2,2'));assert.equal(voxelSurface(a).length,6);assert.equal(voxelSurface(a,{merge:false}).length,24);
const shared=indexVoxelOwners([{id:'a',cells:a},{id:'b',cells:a}]);assert.equal(shared.cells.size,8);assert.equal(shared.shared,8);assert.deepEqual(shared.cells.get('0,0,0').owners,['a','b']);
const b=voxelizeBoxFaces([...box([.5,.5,.5],[.4,.4,.4]),...box([5.5,.5,.5],[.4,.4,.4])]);assert.equal(b.size,2);assert.ok(!b.has('3,0,0'));
// Compare the optimized long-segment raster against brute force OBB
// intersection for independently specified rotations/positions.
let tested=0;for(const deg of [0,15,30,45,70,90])for(const origin of [[.2,.7,.4],[3.5,5.1,-.2]]){
 const q=new T.Quaternion().setFromAxisAngle(new T.Vector3(0,0,1),deg*Math.PI/180),s=[.55,23.2,.35],poly=box(origin,s,q),got=voxelizeBoxFaces(poly),ref=new Set(),obb=new OBB(new T.Vector3(...origin),new T.Vector3(...s.map(v=>v/2)),new T.Matrix3().setFromMatrix4(new T.Matrix4().makeRotationFromQuaternion(q))),bounds=new T.Box3().setFromPoints(poly.flatMap(p=>p.v));
 for(let x=Math.floor(bounds.min.x);x<Math.ceil(bounds.max.x);x++)for(let y=Math.floor(bounds.min.y);y<Math.ceil(bounds.max.y);y++)for(let z=Math.floor(bounds.min.z);z<Math.ceil(bounds.max.z);z++){
 const a=new T.Box3(new T.Vector3(x+1e-7,y+1e-7,z+1e-7),new T.Vector3(x+1-1e-7,y+1-1e-7,z+1-1e-7));if(obb.intersectsBox3(a))ref.add(cellKey(x,y,z));}
 assert.deepEqual(new Set(got.keys()),ref);tested++;
}
console.log('PASS sparse occupancy and exposed surfaces; '+tested+' rotated long solids match brute-force geometry intersection');
