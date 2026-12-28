// No teleport: the initial rigid-body pose, velocity and spin are assigned at
// creation; the exact same center is used for overlap admission.
import assert from 'node:assert/strict';
import {initPhysics,createLab} from './physics.mjs';
import {RADIUS,PITCH} from './catalog.mjs';
await initPhysics();
const lab=createLab('m56',{sourceHandoff:'b01'});
const pos=lab.strip.p(-.075,-RADIUS-.152,0);
const vel=[.2,-.1,.03],spin=[1,2,3];
assert.equal(lab.injectAtBoundary('ordinary',pos,vel,spin),true);
const b=lab.balls[0].body;
const approx=(actual,expected)=>actual.forEach((x,i)=>assert.ok(Math.abs(x-expected[i])<1e-6));
approx(Object.values(b.translation()),pos.map(x=>x*PITCH));
approx(Object.values(b.linvel()),vel);
approx(Object.values(b.angvel()),spin);
assert.equal(lab.injectAtBoundary('metal',pos,vel),false);
assert.equal(lab.balls.length,1);
assert.throws(()=>lab.injectAtBoundary('metal',[NaN,0,0],vel),RangeError);
assert.throws(()=>lab.injectAtBoundary('unknown',pos,vel),RangeError);
assert.equal(lab.balls.length,1);
lab.free();
console.log('Boundary admission: initial position/velocity/spin, occupied refusal, invalid input refusal: PASS');
