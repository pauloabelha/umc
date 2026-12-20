import test from 'node:test';
import assert from 'node:assert/strict';
import { validatePort,placePort,mate } from './ports.mjs';

const port=(cell,face,role)=>({cell,face,role});
const first=port([0,0,0],'south','out'), second=port([0,0,1],'north','in');

test('Each port is on an exposed face of an occupied integer cell',()=>{
  const cells=[[0,0,0],[1,0,0]];
  validatePort(first,cells);
  for(const invalid of [port([.5,0,0],'south','out'),port([2,0,0],'south','out'),
    port([0,0,0],'east','out')]) assert.throws(()=>validatePort(invalid,cells));
});
test('Mating is an adjacent pair of opposite faces with matching roles',()=>{
  assert(mate(first,second));
  assert(!mate(first,port([0,0,0],'north','in')));
  assert(!mate(first,port([1,0,1],'north','in')));
  assert(!mate(first,port([0,0,1],'east','in')));
  assert(!mate(first,{...second,role:'out'}));
});
test('Adjacent faces remain mates under signed translation and quarter turns',()=>{
  const origin=[-11,4,7];
  for(let yaw=-4;yaw<=4;yaw++) assert(mate(placePort(first,origin,yaw),placePort(second,origin,yaw)));
  assert.deepEqual(placePort(port([0,0,0],'east','out'),[0,0,0],1),
    port([0,0,-1],'north','out'));
});
