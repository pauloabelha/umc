// Independent graph replay of the canonical JavaScript elaboration.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';
const source=new URL('../../../papers/umc-course/engine/room-topology.mjs',import.meta.url);
const bytes=readFileSync(source),hash=createHash('sha256').update(bytes).digest('hex');
assert.equal(hash,'dddc0427a3075891019e4657d8a8b3c52d62ac5dbc18d5ad2d22ce36a288e673');
const room=elaborateRoom(), nodes=room.pieces.map(x=>x.id);
const links=room.routes.map(r=>({id:r.id,from:r.from,to:r.to,a:r.from.split('.')[0],b:r.to.split('.')[0]}));
assert.equal(links.length,20);assert.equal(nodes.length,17);
const name={B:'barrel',X:'sorter',C:'control',H:'helper',D:'data',S0:'arm0',S1:'arm1',L:'inletL',S:'inletS','0':'exit0','1':'exit1',Lexit:'exitL'};
const lean=readFileSync(new URL('./RoomSingleSeam.lean',import.meta.url),'utf8');
const edgeBody=lean.split('def edge (')[1].split('def Descends')[0];
const edgeLines=[...edgeBody.matchAll(/^  \| (\d+|_) => \((\w+),(\w+)\)$/gm)];
assert.equal(edgeLines.length,20);
for(const [j,r] of links.entries()){
 const [,i,a,b]=edgeLines[j];assert.equal(Number(i==='_'?19:i),r.id);
 assert.equal(a,name[r.a]??r.a);assert.equal(b,name[r.b]??r.b);
}
function heights(cut){
 const done=new Map(),stack=new Set();
 function height(v){
  if(stack.has(v))throw Error('cycle');
  if(done.has(v))return done.get(v);
  stack.add(v);let h=0;
  for(const l of links)if(l.id!==cut&&l.a===v)h=Math.max(h,1+height(l.b));
  stack.delete(v);done.set(v,h);return h;
 }
 try{for(const n of nodes)height(n);return Object.fromEntries(nodes.map(n=>[n,done.get(n)]));}
 catch(e){if(e.message!=='cycle')throw e;return null;}
}
assert.equal(heights(-1),null);
const accepted=[],rejected=[];
for(const l of links){
 const h=heights(l.id);
 if(!h){rejected.push(l.id);continue;}
 for(const t of links)if(t.id!==l.id)assert(h[t.a]>h[t.b]);
 accepted.push({id:l.id,from:l.from,to:l.to,heights:h,minimumPoweredGain:h[l.b]-h[l.a]});
}
assert.deepEqual(accepted.map(x=>x.id),[8,12]);assert(accepted.every(x=>x.minimumPoweredGain===8));
assert.equal(rejected.length,18);
console.log(JSON.stringify({scope:'strict integer node heights only; not physical routing or stock fit',sourceSHA256:hash,links,nodes,accepted,rejected,zeroPoweredFeasible:false},null,2));
