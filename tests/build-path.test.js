import test from 'node:test';
import assert from 'node:assert/strict';
import {makeExperiment} from '../src/simulator/catalog.js';
import {createSession} from '../src/simulator/session.js';

for (const start of ['left','right']) test(`One-Bit Loop: one physical ball flips at every lap from ${start}`,async()=>{
 const session=await createSession(makeExperiment({component:'toggle-loop',initialState:start}),'cpu');
 let lastLap=0, expected=start;
 try {
  for(let frame=0;frame<2700&&lastLap<4;frame++) {
   const {current,componentStates,result}=await session.step();
   assert.equal(result,null); assert.equal(current.id,'marble');
   if(current.laps===lastLap+1) {
    expected=expected==='left'?'right':'left';
    assert.equal(componentStates.gate,expected);
    lastLap++;
   } else assert.ok((current.laps??0)===lastLap);
  }
  assert.equal(lastLap,4);
 } finally {await session.dispose();}
});

test('Two-Bit Carry finishes at the high gate with 10 after one physical passage', async()=>{
 const session=await createSession(makeExperiment({component:'two-bit-carry'}),'cpu');
 try {
  let state;
  for(let frame=0;frame<360;frame++){
   state=await session.step(); if(state.result)break;
  }
  assert.equal(state.result?.status,'exited');
  assert.equal(state.result?.component,'bit-1');
  assert.equal(state.result?.output,'left');
  assert.equal(state.current.id,'marble');
  assert.deepEqual(state.componentStates,{'bit-0':'left','bit-1':'right'});
 } finally {await session.dispose();}
});
