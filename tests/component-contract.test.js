import {stateReader, transitionCases} from '../research/vtech/lab/booklet/library/table.mjs';
import test from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {parallel,series} from '../src/wiring.js';
import {compileMechanics} from '../src/mechanics/contract.js';
import {rfBit,rfDecjz} from '../research/vtech/lab/booklet/library/rf-bit.mjs';
import {portFields} from '../research/vtech/lab/booklet/controls.mjs';
import {VTechBuilder} from '../research/vtech/lab/booklet/library/physical-plan.mjs';
import {componentCatalog,makeExperiment} from '../src/simulator/catalog.js';

const payload = (id,material='C') => ({id,material,position:[0,0,0],velocity:[1,0,0],spin:[0,0,0]});
const delay = () => event => ({...event,time:event.time+1});

test('a shallow query does not build a lazy tree, and compiled aliases are reusable', () => {
  let builds=0;
  const root=Component.compose({id:'demo',kind:'test',inputs:['start'],outputs:['end'],build() {
    builds++;
    const leaf=Component.leaf({id:'part',kind:'test',inputs:['enter'],outputs:['exit'],receive() {}});
    return {children:[leaf],wires:[{from:'demo.start',to:'part.enter'},{from:'part.exit',to:'demo.end'}]};
  }});
  const info=Component.describe(root);
  assert.equal(info,Component.describe(root));
  assert.equal(info,Component.describe(info));
  assert.equal(portFields(root)[0].options[0].value, 'start');
  assert.equal(builds,0);
  const plan=Component.compile(root);
  assert.strictEqual(plan,Component.compile(root));
  assert.equal(builds,1);
  assert.deepEqual(plan.inputs.start,{component:0,port:'enter'});
  assert.deepEqual(plan.outputs.end,{component:0,port:'exit'});
  assert.equal(plan.links.length,0);
  assert.throws(()=>plan.leaves[0].path.push('x'));
  assert.throws(()=>compileMechanics(root,{leaf:()=>null}),/Missing mechanical profile/);
});

test('physical installation, timing and controls share one actual path through two installed tracks', () => {
  const {circuit}=makeExperiment({component:'two-tracks'});
  const root=circuit.contract(), topology=Component.compile(root);
  const builder=new VTechBuilder(root), physical=builder.plan;
  assert.equal(circuit.contract(),root);
  assert.notEqual(builder.semantic(),builder.semantic());
  assert.equal(physical.missing.length,0);
  assert.deepEqual(physical.connections,circuit.connections);
  const port=portFields(root)[0].options[0].value;
  assert.equal(physical.inputs[port].component,circuit.instances[0].id);
  for (const duration of [1,3]) {
    let n=0;
    const timed=builder.timed({
      leaf(def,path) {
        n++;
        assert(Component.describe(def).capabilities.physical);
        assert.equal(path.at(-1),def.id);
        return {initialState:()=>0,transition:(count,e)=>[{
          state:count+1,readyAt:e.time+duration,
          outputs:[{port:def.outputs[0],marble:e.marble,time:e.time+duration}],
        }]};
      },
      handoff:delay,
    });
    assert.equal(timed.plan,topology);
    const initial=timed.initialState();
    const events=[0,duration].map(time=>({port,time,marble:payload('C'+time)}));
    const [r]=timed.run(initial,events);
    assert.equal(r.status,'ready');
    assert.deepEqual(r.outputs.map(o=>o.time),[2*duration+1,3*duration+1]);
    assert(r.outputs.every(o=>o.port===root.outputs[0]));
    assert.equal(timed.run(initial,[events[0],events[0]])[0].status,'unsupported-overlap');
    assert.deepEqual(Object.values(initial.state),[0,0]);
    assert.deepEqual(Object.values(r.state),[2,2]);
    assert.equal(n,2);
  }
});

// Synthetic timing experiment only. The real leaf transitions decide ALL
// branches. Unit service, unit wire delay and staggered discharges are fixtures.
const clock={
  leaf(node) {
    return {
      initialState() {
        const s=node.initialState();
        s.held=s.held.map(m=>payload(m.id,m.material));
        return s;
      },
      transition(s,e) {
        const r=node.step({[e.port]:[e.marble]},s);
        const outputs=Object.entries(r.outputs).flatMap(([port,tokens])=>
          tokens.map((marble,i)=>({port,marble,time:e.time+1+i})));
        return [{state:r.state,outputs,readyAt:e.time+Math.max(1,outputs.length)}];
      },
    };
  },
  handoff:delay,
};

test('real RF and DECJZ definitions retain exits, data and residents under an explicit synthetic clock', () => {
  let cases=0;
  for (const size of [2,4]) for (let word=0; word<2**size; word++) {
    const bits=word.toString(2).padStart(size,'0');
    const root=size===2 ? rfBit(+bits[0],+bits[1]) : rfDecjz(bits);
    const timed=compileMechanics(root,clock);
    for (const port of root.inputs) {
      const ideal=root.session();
      let snapshot=timed.initialState(), time=0;
      for (let n=0;n<2;n++) {
        const marble=payload('call'+n);
        const expected=ideal.run({[port]:[marble]});
        const [actual]=timed.run(snapshot,[{port,time,marble}]);
        assert.equal(actual.status,'ready',bits+' '+port);
        assert.equal(actual.outputs.length,1);
        assert.equal(actual.outputs[0].marble,marble);
        assert.deepEqual(expected.outputs[actual.outputs[0].port],[marble]);
        for (const {path} of timed.plan.leaves) {
          const ids=path.slice(1);
          const wanted=ids.reduce((s,id)=>s.children[id],ideal.state);
          const got=ids.reduce((s,id)=>s.state[id],actual);
          assert.deepEqual(got.value,wanted.value);
          assert.deepEqual(got.held.map(m=>m.id),wanted.held.map(m=>m.id));
        }
        snapshot=actual;
        time=actual.readyTime;
        cases++;
      }
    }
  }
  assert.equal(cases,48);
});

test('a standalone leaf and a placed occurrence can both be interpreted directly', () => {
  const {instance} = makeExperiment({component:'straight-track'});
  for (const node of [instance.component, instance]) {
    const view = Component.describe(node);
    const timed = compileMechanics(node,{
      leaf: () => ({
        initialState: () => 0,
        transition: (state, e) => [{
          state:state+1, readyAt:e.time+1, outputs:[{...e,time:e.time+1,port:'out'}],
        }],
      }),
    });
    assert.deepEqual(timed.plan.leaves[0].path,[view.id]);
    const [result] = timed.run(timed.initialState(),[{port:'in',time:0,marble:payload('a')}]);
    assert.equal(result.state[view.id],1);
    assert.equal(result.outputs[0].port,'out');
  }
});

test('the inspector distinguishes equal local names without enumerating on live reads', () => {
  function cell(id,initial) {
    const bit = Component.leaf({
      id:'bit',inputs:['set'],outputs:['ok'],initial,probe:{binary:true},
      receive:({token,value})=>({value:1-value,held:[],emitted:[token],output:'ok'}),
    });
    return parallel(id,bit);
  }
  const pair = parallel('pair',cell('left',0),cell('right',1));
  assert.equal(stateReader(pair)(pair.initialState()),'10');
  assert.deepEqual(transitionCases(pair,'idle').map(r=>r.before),['00','01','10','11']);
  const big = parallel('bits',...Array.from({length:64},(_,i)=>cell('cell'+i,1)));
  assert.equal(stateReader(big)(big.initialState()),'1'.repeat(64));
});

test('the entire catalog round trips through Component without losing a socket or link', () => {
  const key = ({from,to}) => [from.component,from.port,to.component,to.port].join('.');
  for (const {id} of componentCatalog) {
    const {circuit} = makeExperiment({component:id});
    const root = circuit.contract(), plan = Component.compile(root);
    assert.equal(Component.describe(root).capabilities.physical,circuit.physicalSupported,id);
    const address = ({component,port}) => ({component:plan.leaves[component].node.placement.id,port});
    assert.equal(plan.leaves.length,circuit.instances.length,id);
    assert.deepEqual(plan.links.map(({from,to})=>key({from:address(from),to:address(to)})).sort(),
      circuit.connections.map(key).sort(),id);
    for (const {node} of plan.leaves) Component.assertInterface(node,node.placement);
    for (const side of ['inputs','outputs']) {
      assert.deepEqual(Object.keys(plan[side]),root[side],id);
      for (const [name,socket] of Object.entries(plan[side])) {
        const {component,port} = address(socket);
        assert.equal(name,component+'/'+port);
      }
    }
  }
});
