// Enumerate all 2^14 priority streams for every boundary state, retaining
// each distinct contact trace. The limit follows OneBarrel.roomTravel.
import assert from 'node:assert/strict';
import {OneBarrelNet} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {elaborateRoom,nativeEventPath} from '../../../papers/umc-course/engine/room-topology.mjs';
import {LeafNet} from './leaf-net.mjs';

const room = elaborateRoom();
// Generate each delayed state through a real Blind visit. Its fixed return
// feeds the chosen inlet, and the full retained snapshot is the test input.
const starts = new Map();
for (const entry of [0,1]) for (const q of [0,1]) for (const stage of [0,1,2]) {
  const wire = Int32Array.of(-2,-3,entry);
  const net = new OneBarrelNet(wire,Uint8Array.of(stage ? 1-q : q),
    stage ? 1 : entry,{priority:'random',idle:'hold'});
  if (stage) {
    let tick = 0;
    net.random = () => (stage === 1 && ++tick === 9) ? 0 : 1;
    net.step();
  }
  assert.equal(net.cursor,entry);
  assert.equal(net.bits[0],q);
  assert.equal(net.stages[0],stage);
  starts.set([entry,q,stage].join(),{wire,snapshot:net.snapshot()});
}
function run(Net, {entry,q,stage,order}, roomTemplate = room) {
  const {wire,snapshot} = starts.get([entry,q,stage].join());
  const n = Net.restore(wire,snapshot,{priority:'random',idle:'hold',roomTemplate});
  let k = 0;
  n.random = () => (order >> k++) & 1;
  const events = [];
  const crossing = n.step(e=>events.push(e));
  return {events,crossing,after:n.snapshot()};
}

let streams = 0;
const traces = [], seen = new Set();
for (const entry of [0,1]) for (const q of [0,1]) for (const stage of [0,1,2]) {
  for (let order=0; order < 2**14; order++) {
    const args = {entry,q,stage,order};
    const a = run(LeafNet,args), b = run(OneBarrelNet,args);
    streams++;
    // A trace is determined by its initial condition and actual actor sequence.
    const actors = x => x.events.map(e=>e.who[0]).join('');
    assert.equal(actors(a), actors(b));
    const key = [entry,q,stage,actors(a)].join('/');
    if (seen.has(key)) continue;
    seen.add(key);
    assert.deepEqual(a.after,b.after);
    assert.deepEqual(a.crossing,b.crossing);
    const path = [], contacts = [];
    for (const [i,e] of a.events.entries()) {
      const {device,marble,routeIds,ingressIds,...contact} = e;
      assert.deepEqual(contact,b.events[i]);
      assert.deepEqual(routeIds,nativeEventPath(room,e));
      assert.deepEqual(ingressIds,i===0 ? room.chains.get(entry?'L.out':'S.out') : []);
      contacts.push(device+'/'+marble);
      path.push(...ingressIds,...routeIds);
    }
    traces.push({...args, contacts, path, crossing:a.crossing, due:a.after.debt});
  }
}
// Delete each socket in the template. Leave its chain cache intact, so an
// implementation that follows cached traces or jumps directly cannot pass.
const cuts = room.routes.map(({id,from,to})=>{
  const trace = traces.find(t=>t.path.includes(id));
  assert.ok(trace,'Unvisited local edge '+id);
  const broken = {...room,routes:room.routes.filter(r=>r.id!==id)};
  assert.throws(()=>run(LeafNet,trace,broken),
    {message:'Disconnected room output '+from});
  return {id,from,to,trace:traces.indexOf(trace)};
});
assert.equal(cuts.length,20);
console.log(JSON.stringify({streams,distinct:traces.length,cuts,traces}));
