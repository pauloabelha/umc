import assert from 'node:assert/strict';
import {m08Dynamics} from './dynamics.mjs';
const failures=[],passes=[];
for(const start of [0,1])for(const x of [0,-.025,.025])for(const z of [0,-.025,.025]){
 const s=await m08Dynamics(start);let expected=start;
 for(let i=0;i<10;i++){
  s.drop({x,z});for(let j=0;j<2000&&!s.ready;j++)s.step();expected=1-expected;
  const e=s.events.at(-1);if(!s.ready||e?.marble!==i+1||e.out!==expected||e.pose!==expected){failures.push({start,x,z,i,expected,ready:s.ready,exit:s.exit,angle:s.angle,ball:s.ball});break;}
  passes.push({start,x,z,i,exit:e.out,pose:e.pose,tick:e.tick,readyTick:e.readyTick});
 }
 s.dispose();
}
console.log(JSON.stringify({model:'uncalibrated M08 candidate, central release, repeated worlds with retained rocker',passed:passes.length,failures,rows:passes},null,2));
assert.equal(failures.length,0);assert.equal(passes.length,180);
