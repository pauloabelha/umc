import test from 'node:test';
import assert from 'node:assert/strict';
import { inwardCrossing } from './crossing.mjs';

const port={position:[.090,.060,0],normal:[0,0,-1],up:[0,1,0]};
const aperture={side:[-.025,.025],up:[0,.05],edgeBand:0};
const pair=(x0,x1)=>[
  {id:7,time:0,position:[.09+x0,.08,-.0005]},
  {id:7,time:1/960,position:[.09+x1,.08,.0005]}
];
const endpointInside=b=>Math.abs(b.position[0]-.09)<.025;
for(const [x0,x1,end,expected] of [[.0252,.0249,true,'outside'],[.0248,.0251,false,'inside']]) {
  test(`Opposite endpoint verdict: chord is ${expected}`,()=>{
    const [a,b]=pair(x0,x1);
    const r=inwardCrossing(a,b,port,aperture);
    assert.equal(endpointInside(b),end);
    assert.equal(r.verdict,expected);
    assert.equal(r.point[2],0);
    assert.deepEqual(r.bracket,[0,1/960]);
    assert.equal(inwardCrossing(a,b,port,{...aperture,edgeBand:.0001}).verdict,'uncertain');
  });
}
test('Different ID, reverse direction, and endpoint already inside are not entrances',()=>{
  const [a,b]=pair(0,0);
  assert.equal(inwardCrossing(a,{...b,id:8},port,aperture).kind,'different-body');
  assert.equal(inwardCrossing({...b,time:0},{...a,time:1},port,aperture).kind,'no-inward-crossing');
  assert.equal(inwardCrossing({...b,time:0},b,port,aperture).kind,'no-inward-crossing');
});
test('Exact face sample counts once; ambiguous contact is not accepted',()=>{
  const [a,b]=pair(0,0);
  const middle={...b,time:b.time/2,position:[.09,.08,0]};
  assert.equal(inwardCrossing(a,middle,port,aperture).verdict,'inside');
  assert.equal(inwardCrossing(middle,b,port,aperture).kind,'no-inward-crossing');
  assert.equal(inwardCrossing(a,b,port,{...aperture,contactAmbiguous:true}).verdict,'uncertain');
});
test('Center-cell transition is not proof of using the aperture',()=>{
  const [a,b]=pair(.040,.040);
  assert.notEqual(Math.floor(a.position[2]/.06),Math.floor(b.position[2]/.06));
  assert.equal(inwardCrossing(a,b,port,aperture).verdict,'outside');
});
