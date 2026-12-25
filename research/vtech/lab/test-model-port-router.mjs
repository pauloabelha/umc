import assert from 'node:assert/strict';
import {modelPortRoute} from './model-port-router.mjs';
import {Circuit} from '../../../src/circuit.js';
const port=(direction,position,normal)=>({direction,position,normal,up:[0,1,0]});
const from=port('output',[0,0,0],[1,0,0]);
const route=modelPortRoute(from,port('input',[.54,.18,0],[-1,0,0]));
assert.equal(route.status,'port-mated-model-route');
assert.deepEqual(route.recipes,['lift-M09','lift-M09','lift-M09']);
assert.equal(route.instances.length,3);
assert.equal(route.clearanceCertified,false); // adjacent models unqualified
assert.equal(route.stockFit,false);
new Circuit(route.instances,{connections:route.wires});
const bend=modelPortRoute(from,port('input',[.12,0,.12],[0,0,-1]));
assert.deepEqual(bend.recipes,['curve-right']);
const level=modelPortRoute(from,port('input',[.18,-.06,0],[-1,0,0]));
assert.deepEqual(level.recipes,['ramp']);
assert.equal(modelPortRoute(from,port('input',[.18,.06,0],[-1,0,0]),{allow:()=>false}).status,'unresolved');
assert.throws(()=>modelPortRoute(from,port('input',[.175,.06,0],[-1,0,0])),/Off model/);
console.log('PASS discrete exact model-part routes: three distinct lifted pieces, curve, ramp, rejected unavailable route. NO swept clearance or stock qualification.');
