import test from 'node:test';
import assert from 'node:assert/strict';
import {EventQueue} from '../../src/simulator/event-queue.js';

test('heap agrees with an independent stable sorted-list oracle on seeded push/pop traces',()=>{
  for(const seed of [1,123456789,0xfedcba98,0xffffffff]) {
    let value=seed;
    const next=()=>{value=(Math.imul(value,1664525)+1013904223)>>>0; return value>>>8;};
    const q=new EventQueue(), oracle=[];
    for(let id=0;id<1500;id++) {
      if(next()%4!==0||!oracle.length) {
        const event={id,time:next()%47};
        q.push(event);
        oracle.push(event);
        oracle.sort((a,b)=>a.time-b.time||a.id-b.id);
      } else assert.equal(q.pop()?.id,oracle.shift()?.id,`${seed}/${id}`);
      assert.equal(q.peek()?.id,oracle[0]?.id,`${seed}/${id}`);
    }
    for(const event of oracle) assert.equal(q.pop()?.id,event.id,`drain ${seed}`);
    assert.equal(q.pop(),null);
  }
});
