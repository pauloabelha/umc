import assert from 'node:assert/strict';
import test from 'node:test';
import {Component} from '../src/component.js';
import {parallel, series} from '../src/wiring.js';
import {compileMechanics, composeNetwork, mechanicalComponent} from '../src/mechanics/contract.js';

const track = id => Component.leaf({id, inputs:['in'], outputs:['out'], receive() {}});
const request = (port, time, id) => ({
  port, time, marble:{id, material:'C', position:[0,0,0], velocity:[1,0,0], spin:[0,0,0]},
});
const model = {
  leaf: () => ({
    initialState: () => 0,
    transition: (count, e) => [{
      state:count+1, readyAt:e.time+1, outputs:[{port:'out', time:e.time+1, marble:e.marble}],
    }],
  }),
  handoff: () => e => ({...e, time:e.time+1}),
};

test('pausing between simultaneous contacts and inside a nested line preserves the whole run', () => {
  const root = parallel('board', track('short'), series('pair', track('A'), track('B')));
  const full = compileMechanics(root, model);
  const timed = compileMechanics(root, model, {maxEvents:1});
  const arrivals = [request('short/in',0,'a'), request('pair/A/in',0,'b'), request('short/in',2,'c')];
  const [expected] = full.run(full.initialState(), arrivals);
  const [first] = timed.run(timed.initialState(), arrivals);
  assert.equal(first.status, 'running');
  assert.equal(first.outputs[0].port, 'short/out');
  assert.throws(() => timed.run(first, arrivals));
  const saved = structuredClone(first);
  const [second] = timed.run(first, []);
  assert.deepEqual(first, saved);
  assert.deepEqual(second.pending.map(e => e.time), [2,2]);
  const [third] = timed.run(second, []);
  const [done] = timed.run(third, []);
  assert.deepEqual([first,second,third,done].map(r => r.steps), [1,2,3,4]);
  assert.deepEqual(done, expected);
  assert.equal(done.status, 'ready');
  assert.equal(done.outputs.length, 3);
  const [next] = timed.run(done, [request('short/in',done.readyTime,'d')]);
  assert.equal(next.steps, 1);
  assert.deepEqual(next.outputs.map(e => e.marble.id), ['d']);
  assert.equal(next.state.short, 3);
});

test('diagnostic outcomes cannot be resumed as ready states', () => {
  const initial = {state:{A:null}, readyAt:{A:0}};
  const event = {...request('in',0,'a'), component:'A'};
  for (const [status, arrivals, outcomes] of [
    ['failed', [event], [{status:'failed', reason:'jam'}]],
    ['inadmissible', [event], []],
    ['unsupported-overlap', [event,event], []],
  ]) {
    const part = mechanicalComponent({definition:track('A'), transition:() => outcomes});
    const net = composeNetwork([part], []);
    const [result] = net.run(initial, arrivals);
    assert.equal(result.status, status);
    assert.throws(() => net.run(result, []), /Cannot resume/);
  }
});

test('finite alternatives resume independently from their own saved state', () => {
  const part = mechanicalComponent({
    definition:track('A'),
    transition: (state, e) => state === null
      ? [1,2].map(delay => ({state:delay, readyAt:e.time, outputs:[]}))
      : [{state, readyAt:e.time+state, outputs:[{port:'out', time:e.time+state, marble:e.marble}]}],
  });
  const net = composeNetwork([part], [], {maxEvents:1});
  const arrivals = [0,1].map(time => ({...request('in',time,String(time)), component:'A'}));
  const branches = net.run({state:{A:null},readyAt:{A:0}}, arrivals);
  assert.equal(branches.length, 2);
  const exits = branches.map(branch => {
    assert.throws(() => net.run(branch, arrivals), /arrivals/);
    const [done] = net.run(branch, []);
    assert.equal(done.steps, 2);
    assert.equal(done.status, 'ready');
    return done.outputs[0].time;
  });
  assert.deepEqual(exits.sort(), [2,3]);
});
