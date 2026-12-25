import assert from 'node:assert/strict';
import {elaborateRoom} from './room-topology.mjs';
import {roomGeometryManifest} from './crystal-room-3d.mjs';
import {connectStaticRoom} from './vtech-port-adapters.mjs';
const l=elaborateRoom(),m=roomGeometryManifest(l),eq=(a,b)=>a.every((x,i)=>Math.abs(x-b[i])<1e-9);
assert.equal(m.connections.connectedMouths,40);assert.equal(m.connections.wheelModels,20);assert.equal(m.connections.stockFit,false);
for(const r of m.connections.routes){
 const first=r.chain[0],last=r.chain.at(-1);assert.ok(eq(first.from,m.modelPorts.get(r.from).position));assert.ok(eq(last.to,m.modelPorts.get(r.to).position));
 assert.ok(r.out.length>0&&r.input.length>0);
 for(let i=1;i<r.chain.length;i++)assert.ok(eq(r.chain[i-1].to,r.chain[i].from));
 for(const seg of r.chain)if(seg.to[1]>seg.from[1]+1e-9)assert.ok(['powered-up','wheel-model'].includes(seg.kind));
 const g=m.staticRuns[r.id];assert.ok(g.groups.length===r.segments.filter(s=>s.kind!=='powered-up').length+1);assert.ok(g.groups.every(q=>q.polys.length));assert.deepEqual(g.unbuiltAscents,r.segments.filter(s=>s.kind==='powered-up'));
}
const missing=new Map(m.modelPorts);missing.delete(l.routes[0].from);assert.throws(()=>connectStaticRoom(l,missing,m.liftPorts),/Unmapped mouth/);
console.log('PASS: 40 exact mouth endpoints, 20 M09 modeled inlet/outlet chains, all endpoint joins and rise labels; missing mouth rejected. Stock fit and clearance remain false.');
