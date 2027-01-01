import assert from 'node:assert/strict';
import test from 'node:test';
import {Component} from '../src/component.js';
import {straightTrack} from '../src/components/straight-track.js';
import {componentCatalog, makeExperiment} from '../src/simulator/catalog.js';
import {makePathExperiment} from '../src/simulator/path-experiment.js';
import {createSession} from '../src/simulator/session.js';
import {experimentPresentation} from '../src/simulator/component-browser.js';

const entry = {label: 'Custom path'};
function renamed(fixture) {
  const track = straightTrack();
  return new Component({
    ...track, name: 'Novel', fixture,
    ports: {start: track.ports.in, finish: track.ports.out},
    semantic({input, marble}) {
      assert.equal(input, 'start');
      return {output: 'finish', marble};
    },
  });
}

test('Catalog metadata is data and each path takes its fixture from the part', () => {
  assert.deepEqual(structuredClone(componentCatalog), componentCatalog);
  for (const [component, speed] of [
    ['straight-track', .4], ['two-tracks', .4], ['curve-track', .4],
    ['ramp', 0], ['ferry', 0], ['closed-loop', 0],
  ]) {
    const {instance, marble, input} = makeExperiment({component});
    const view = Component.describe(instance);
    assert(Object.isFrozen(view.fixture.point));
    assert.equal(input, view.inputs[0]);
    assert.equal(Math.hypot(...marble.velocity), speed);
  }
});

test('A new part brings its named ports and fixture to both backends', async t => {
  const track = renamed({point: [.02,0,0], speed: .4});
  const path = makePathExperiment(entry, [
    track.instantiate('one'),
    track.instantiate('two', {position: track.ports.finish.position}),
  ]);
  assert.equal(path.pathLabel, 'one → two → finish');
  assert.deepEqual(path.circuit.next('one', 'finish'), {component:'two', port:'start'});
  for (const mode of ['semantic', 'cpu']) {
    const session = await createSession(path, mode);
    t.after(() => session.dispose());
    for (let pass = 0; pass < 2; pass++) {
      if (pass) await session.reenterMarble();
      let result;
      for (let i = 0; i < 200 && !result; i++) ({result} = await session.step());
      assert.equal(result?.output, 'finish', mode);
    }
  }
});

test('Release rotates with the placed inlet and a missed plane has an explicit policy', () => {
  const track = renamed({point: [.02,0,0], clearance: .001, speed: .7, timeout: 3, allowMissedPlane: true});
  const part = track.instantiate('lift', {position:[1,0,1], yaw:-Math.PI/2});
  const {marble, observe} = makePathExperiment(entry, [part]);
  assert.deepEqual(marble.position, [1,.012,1.02]);
  assert.equal(marble.velocity[2], .7);
  const before = {position:[1,0,1.29]}, after = {position:[1,0,1.31], time:1};
  assert.equal(observe(before, after), null);
  assert.equal(observe(after, {...after, time:3}).status, 'timeout');
  const strict = makePathExperiment(entry, [renamed({point:[.02,0,0]}).instantiate('plain')]);
  assert.equal(strict.observe({position:[.29,0,0]}, {position:[.31,0,0],time:1}).status, 'escaped');
  assert.throws(() => makePathExperiment(entry, [renamed(null).instantiate('unknown')]), /fixture/);
  const bad = renamed({point: [0,0,0], speed: NaN}).instantiate('bad');
  assert.throws(() => makePathExperiment(entry, [bad]), /Invalid physical fixture/);
});

test('Gate and register displays follow the experiment and the observed states', async t => {
  for (const [component, initial, flipped] of [
    ['t-gate', 'left', 'right'],
    ['toggle-loop', 'left', 'right'],
    ['jump-machine', 'Instruction 1 bit = 0 (left)', 'Instruction 1 bit = 1 (right)'],
    ['two-bit-counter', 'B A = 00 · A: left · B: left', 'B A = 11 · A: right · B: right'],
    ['two-bit-carry', '01 = 1 · live carry state', '10 = 2 · live carry state'],
    ['inc-register', '0111 = 7 · live carry state', '1000 = 8 · live carry state'],
    ['shared-register', '0111 = 7 · live carry state · next return: instruction 2',
      '1000 = 8 · live carry state · next return: instruction 6'],
    ['seven-instruction-lattice', 'a = 0 (00) · b = 0 (00) · next a return: 2',
      'a = 3 (11) · b = 3 (11) · next a return: 6'],
  ]) {
    const experiment = makeExperiment({component, bits:2});
    const display = experimentPresentation(experiment);
    const session = await createSession(experiment, 'semantic');
    t.after(() => session.dispose());
    const {componentStates} = session.snapshot();
    assert.equal(display.readout().gate, '—');
    assert.equal(display.readout(componentStates).gate, initial, component);
    for (const [id, value] of Object.entries(componentStates)) {
      if (value === 'left' || value === 'right') componentStates[id] = value === 'left' ? 'right' : 'left';
    }
    assert.equal(display.readout(componentStates).gate, flipped, component);
  }
});

test('Instruction history and gate formatting support arbitrary names', () => {
  const experiment = makeExperiment({component:'two-tracks'});
  const display = experimentPresentation({
    ...experiment, program:[{id:'start'}, {id:'done'}], trackBetweenInstructions:true,
    registerBanks:{total:['low','high']},
    gateReadout:(states, [register]) => states.switch + ' ' + register.bits,
  });
  const session = {
    marbleHistory(id, {time, limit, components}) {
      assert.deepEqual([id,time,limit], ['ball',10,2]);
      return ['start','i1','done','i7'].filter(part => components.has(part)).map(component => ({component}));
    },
  };
  assert.deepEqual(display.instructions(session, {id:'ball'}, 10), {current:'done', previous:'start'});
  assert.deepEqual(display.readout({switch:'ok',low:'left',high:'right'}), {
    gate:'ok 10', registers:[{name:'total', value:'2', bits:'10'}],
  });
  assert.deepEqual(display.readout().registers, [{name:'total', value:'—', bits:'Awaiting state'}]);
  assert.equal(experimentPresentation(experiment).readout({i1:'left',gate:'right'}).gate, '—');
});

test('Aperture crossings and semantic visits agree on current and preceding instructions', async t => {
  const machine = makeExperiment({component:'seven-instruction-lattice', bits:2});
  const display = experimentPresentation(machine);
  const session = await createSession(machine,'semantic');
  t.after(() => session.dispose());
  for (let i=0; i<200; i++) {
    const step = await session.step();
    const {from, time} = session.traceEvents({limit:1})[0];
    // Replay each actual semantic exit as two samples straddling its plane.
    const {position, normal} = machine.circuit.port(from.component, from.port);
    const sample = d => ({time, position:position.map((x,i) => x + normal[i]*d + (i===1 ? .014 : 0))});
    const current = sample(.001);
    machine.observe(sample(-.001), current);
    const marble = session.locateMarble(machine.marble.id, time);
    const expected = display.instructions(session, marble, time);
    assert.equal(current.instruction, expected.current);
    assert.equal(current.previousInstruction, expected.previous);
    if (step.result) return;
  }
  assert.fail('Two-bit program should have overflowed');
});
