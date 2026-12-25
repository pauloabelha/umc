import assert from 'node:assert/strict';
import {roomStart,roomTick,roomCollect} from './one-barrel-net.mjs';
import {elaborateRoom,nativeEventPath,roomParts,roomEdges} from './room-topology.mjs';
const l=elaborateRoom();
assert.equal(roomParts.length,7);assert.equal(roomEdges.length,15);
assert.equal(l.pieces.filter(p=>p.role==='merge').length,5);assert.equal(l.routes.length,20);
assert.equal(new Set(l.routes.map(r=>r.from)).size,l.routes.length);assert.equal(new Set(l.routes.map(r=>r.to)).size,l.routes.length);
let states=0,events=0;
for(const line of [0,1])for(const b of [0,1])for(const r of [0,1,2]){
 const todo=[roomStart(line,b,r)],seen=new Set();
 while(todo.length){const s=todo.pop(),k=JSON.stringify(s);if(seen.has(k))continue;seen.add(k);states++;if(roomCollect(s))continue;
 for(const first of [false,true]){const e=roomTick(s,first);if(!e)continue;const ids=nativeEventPath(l,{...e,before:s});assert.ok(ids.length);assert.ok(ids.every(i=>i>=0&&i<l.routes.length));events++;todo.push(e.room);}}
}
console.log('PASS',states,'reachable local states;',events,'scheduler transitions all mapped to explicit static edges;',l.routes.length,'transport connections, 5 mergers');
