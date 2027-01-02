import test from 'node:test';
import assert from 'node:assert/strict';
import {Component} from '../src/component.js';
import {Circuit} from '../src/circuit.js';
import {physicalWorld} from '../src/backends/physical.js';
import {drivePose} from '../src/geometry/transforms.js';
import {ferry} from '../src/components/ferry.js';

const distance=(a,b)=>Math.hypot(...a.map((x,i)=>x-b[i]));
const quaternionError=(a,b)=>Math.min(distance(a,b),distance(a,b.map(x=>-x)));
test('A drive snapshot is the observed world transform, independent of the UI and scale',async()=>{
  for(const scale of [1,4]){
    const part=ferry().instantiate('wheel',{position:[.1,.2,.3],yaw:Math.PI/2});
    const circuit=new Circuit([part],{scale});
    const expected=circuit.bodies().filter(b=>b.drive);
    assert(expected.length>0);
    const world=await physicalWorld(circuit,{timestep:Math.sqrt(scale)/960});
    try{
      for(const ticks of [0,123,329,507]){
        for(let i=0;i<ticks;i++)world.step();
        const time=world.snapshot().time;
        assert.equal(world.mechanismSnapshot().length,0,'drive is not a hinge');
        const observed=world.driveSnapshot();
        assert.deepEqual(observed.map(o=>o.id),expected.map(o=>o.id));
        for(const [i,pose] of observed.entries()){
          const command=drivePose(expected[i].drive,time);
          assert(distance(pose.position,command.position)<1e-5);
          assert(quaternionError(pose.rotation,command.rotation)<1e-5);
        }
      }
    }finally{world.dispose()}
    assert.throws(()=>world.driveSnapshot(),/closed/);
  }
});
test('An unpowered Component has no drive observations',async()=>{
  const leaf=new Component({name:'simple',ports:{},expectedDuration:0,evidence:{},semantic(){},physical(){return {bodies:[]}}});
  const world=await physicalWorld(new Circuit([leaf.instantiate('simple')]));
  try{assert.deepEqual(world.driveSnapshot(),[])}finally{world.dispose()}
});
