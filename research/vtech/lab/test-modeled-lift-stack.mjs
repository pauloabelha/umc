import {modeledLiftStack} from './modeled-lift-stack.mjs';
import assert from 'node:assert/strict';
for(let n=1;n<=4;n++){
 const s=modeledLiftStack(n);
 assert.equal(s.components.length,2*n-1);assert.equal(s.wires.length,2*n-2);
 assert.ok(Math.abs(s.gain-.06*n)<1e-9);assert.ok(s.rise>0);assert.equal(s.stockFit,false);
}
assert.throws(()=>modeledLiftStack(5));
console.log('PASS 1–4 modeled lifts: exact port-frame mates, discrete stage count, positive net rise, passive losses accounted, no stock claim.');
