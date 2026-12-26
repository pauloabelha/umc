import assert from 'node:assert/strict';
import {RoomAssembly3D} from '../crystal-room-3d.mjs';
import {room} from './model.mjs';
const view=new RoomAssembly3D({addEventListener(){}},{},{compactSchematic:true,complementPose:true});
assert.equal(view.staticPieces.length,room.pieces.length);
assert.equal(view.staticRuns.length,room.routes.length);
let modeled=0,ports=0;
for(const {p,variants} of view.staticPieces){
 if(p.role.startsWith('boundary'))assert(variants.every(x=>x.polys.length===0),'Boundary sockets are not fake solids');
 else{modeled++;assert(variants.every(x=>x.polys.length>0));}
 for(const name of [...p.inputs,...p.outputs]){
  ports++;assert(view.modelPorts.get(p.id+'.'+name).position.every(Number.isFinite));
 }
}
for(const r of room.routes){
 const v=view.staticRuns.find(x=>x.id===r.id);
 assert.deepEqual(v.groups,[],'Unqualified wires must not become solid tracks');
 assert.equal(v.unbuiltSegments.length,1);
 assert.deepEqual(v.unbuiltSegments[0].from,view.modelPorts.get(r.from).position);
 assert.deepEqual(v.unbuiltSegments[0].to,view.modelPorts.get(r.to).position);
}
assert.equal(modeled,12);assert.equal(view.staticRuns.length,20);
console.log(JSON.stringify({nativeLeaves:7,merges:5,modeled,ports,logicalRoutes:20,solidTracks:0,stockQualified:false}));
import {nativeLattice} from './native-lattice.mjs';
import {direct,newRun} from './model.mjs';
for(const lesson of direct){
 const r=newRun(lesson,lesson.example),g=nativeLattice(r.n),n=r.n.initial.length;
 assert.equal(g.nodes.filter(x=>!x.role.startsWith('boundary')).length,12*n);
 assert.equal(g.links.length,23*n);
 for(const e of g.links)assert(g.byId.has(e.from)&&g.byId.has(e.to));
}
console.log('All seven small direct circuits: complete native lattice links and component IDs.');
