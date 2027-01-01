import assert from 'node:assert/strict';
import {additive,then,serial,transport,track,composeTrace} from '../src/mechanics/transport.js';
const seq=[additive({gain:-4}),additive({gain:10}),additive({gain:-9})];
assert.equal(serial(seq).gain,-3);assert.equal(serial(seq).min,4);
assert.equal(serial(seq).apply(3),null);assert.equal(serial(seq).apply(4),1);
const b=additive({gain:2,max:5}),c=additive({gain:-1,min:4,max:6});
assert.equal(then(b,c).min,2);assert.equal(then(b,c).max,4);
assert.equal(then(b,c).apply(5),null);
assert.equal(serial([additive({max:1}),additive({min:2})]).apply(1),null);
assert.equal(then(transport(x=>x>=0?x*x:null),additive({gain:-2})).apply(2),2);
assert.equal(track({length:1,angle:Math.PI/6,lossCoefficient:0}).apply(0),Math.sin(Math.PI/6));
assert.throws(()=>composeTrace([{id:'unknown'}],()=>null));
assert.equal(composeTrace([{id:'A'},{id:'B'}],x=>x.id==='A'?b:c).apply(2),3);
// Exhaustive small integer check, compared to unoptimized point-by-point
// function application, including impossible intervals and upper bounds.
const all=[];
for(let gain=-2;gain<=2;gain++)for(let min=0;min<=3;min++)for(let max=0;max<=4;max++) all.push(additive({gain,min,max}));
let pairs=0;
for(const a of all)for(const b of all){
 const f=then(a,b);
 for(let x=0;x<=8;x++){
  const y=a.apply(x);
  assert.equal(f.apply(x),y===null?null:b.apply(y));pairs++;
 }
}
// Associativity of the observable partial function, not just net gain.
let triples=0;
const small=all.filter((_,i)=>i%7===0);
for(const a of small)for(const b of small)for(const c of small){
 const f=then(then(a,b),c),g=then(a,then(b,c));
 for(let x=0;x<=8;x++){assert.equal(f.apply(x),g.apply(x));triples++;}
}
console.log(JSON.stringify({pairs,triples,total:pairs+triples}));
import {headEnvelope} from '../src/mechanics/transport.js';
assert.deepEqual(headEnvelope(then(b,c),{lo:2.5,hi:3.5}),{admissible:true,margin:.5,output:{lo:3.5,hi:4.5}});
assert.equal(headEnvelope(then(b,c),{lo:1,hi:3}).admissible,false);
