import test from 'node:test';
import assert from 'node:assert/strict';
import {sampledCenterCell} from '../../src/simulator/active-cell.js';
import {MarbleTracker} from '../../src/simulator/marble-tracker.js';

test('physical center samples use signed half-open cells and one world scale',()=>{
  assert.deepEqual(sampledCenterCell([-.0001,.06,.1199],.06),[-1,1,1]);
  assert.deepEqual(sampledCenterCell([-.0002,.12,.2398],.12),[-1,1,1]);
  assert.equal(sampledCenterCell([0,0,0],0),null);
  assert.equal(sampledCenterCell([NaN,0,0],.06),null);
});

test('bounded history and instruction filters preserve chronological order and the full record',()=>{
  const tracker=new MarbleTracker();
  for(let i=0;i<1000;i++) {
    tracker.enter('m',{component:i%250===0?'instruction':'track',time:i,duration:1,
      input:'in',output:'out',from:[0,0,0],to:[0,0,0]});
    tracker.exit('m',i+1);
  }
  tracker.advanceTo(1000);
  const latest=tracker.history('m',{limit:80});
  assert.equal(latest.length,80);
  assert.equal(latest[0].enteredAt,920);
  assert.deepEqual(tracker.history('m',{time:520,limit:2,components:new Set(['instruction'])})
    .map(x=>x.enteredAt),[250,500]);
  assert.deepEqual(tracker.history('m',{time:2,limit:2}).map(x=>x.enteredAt),[1,2]);
  assert.equal(tracker.history('m').length,1000);
  latest[0].enteredAt=-1;
  assert.equal(tracker.history('m',{limit:80})[0].enteredAt,920);
});
