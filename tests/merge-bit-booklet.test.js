import assert from 'node:assert/strict';
import test from 'node:test';
import {mergeBit,mergeBitLesson} from '../research/vtech/lab/booklet/library/merge-bit.mjs';
import {rfRows,rfState,overlapWitness} from '../research/vtech/lab/booklet/rf-model.mjs';
import {wiringLayout} from '../research/vtech/lab/booklet/rf-layout.mjs';
import {fixtureComponent,fixtureProjection} from '../book/fixture-components.mjs';
import {fixtureWindows} from '../book/fixtures.mjs';

test('Merge followed by Bit: exact source, compact polymorphic rows and serial execution',()=>{
  assert.deepEqual(rfRows(mergeBitLesson),[
    ['left-in','0','1','right: M'],['right-in','0','1','right: M'],
    ['left-in','1','0','left: M'],['right-in','1','0','left: M'],
  ]);
  for(const pose of [0,1]){
    const node=mergeBit(pose),session=node.semantic();
    const meta=node.describe();assert.equal(meta.capabilities.physical,false);
    assert.equal(wiringLayout(meta).edges.length,5);
    const inputs=node.inputs.flatMap(port=>['B','C'].map(material=>({port,material})));
    let value=pose;
    for(let i=0;i<8;i++){
      const {port,material}=inputs[i%4],id='marble-'+i;
      const r=session.run({[port]:[{id,material}]});
      value=1-value;assert(r.ready);assert.equal(rfState(node,r.state).value,String(value));
      assert.deepEqual(r.outputs[value?'right':'left'],[{id,material}]);
    }
    const witness=overlapWitness(node,mergeBitLesson.overlap);
    assert.equal(witness.orders[0].value,String(pose));
    assert.equal(witness.orders[1].value,String(pose));
    assert.notDeepEqual(witness.orders[0].exits,witness.orders[1].exits);
    assert.equal(rfState(node,session.state).value,String(pose),'witness must not alter live session');
    const address=fixtureWindows['component-merge-bit'];
    assert.equal(fixtureProjection(address),mergeBitLesson);
    const selected=fixtureComponent(address,address.profiles[pose]);
    assert.deepEqual(selected.wires,node.wires);
    assert.equal(rfState(selected,selected.semantic().state).value,String(pose));
  }
});
