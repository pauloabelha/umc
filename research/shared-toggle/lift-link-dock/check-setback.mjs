import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {rad} from '../lift-captive-link/geometry.mjs';

const rows=JSON.parse(readFileSync(process.argv[2],'utf8'));
assert.equal(rows.length,4);
for(const hz of [960,1920]) for(const setback of [0,.00015]) {
  const matching=rows.filter(row=>row.hz===hz&&row.setback===setback);
  assert.equal(matching.length,1);
  const [{static:loads,dynamic}]=matching;
  assert.equal(loads.length,4);
  const pick=(cut,loaded)=>{
    const m=loads.filter(r=>r.cut===cut&&r.loaded===loaded);
    assert.equal(m.length,1);
    return m[0];
  };
  const unloaded=pick(false,false), loaded=pick(false,true);
  assert.ok(loaded.minAngle>=rad(.25)&&loaded.maxAngle<=rad(5));
  assert.ok(loaded.maxStroke<=.00025&&loaded.maxBearing<=.00025);
  assert.ok(loaded.minNormalZ>=.95&&unloaded.minNormalZ>=.95);
  const torque=.005*9.81*Math.tan(.11)*.0197;
  assert.ok((loaded.force-unloaded.force)*.011>=torque/2);
  for(const load of loads) {
    assert.equal(load.wrongImpulse,0);
    if(load.cut) {
      assert.equal(load.force,0);
      if(load.loaded) assert.ok(Math.max(Math.abs(load.minAngle),Math.abs(load.maxAngle))<=rad(.10));
    }
  }
  assert.equal(dynamic.length,3);
  for(const mode of ['solid','pad-cut','rod-cut']) {
    const result=dynamic.filter(r=>r.mode===mode);
    assert.equal(result.length,1);
    assert.equal(result[0].passed,mode!=='solid'||setback!==0,`${hz} Hz ${setback} ${mode}`);
  }
}
console.log('Both static controls, baseline dry misses and all six setback dry passes verified.');
