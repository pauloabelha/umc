import assert from 'node:assert/strict';
import {Adder3Machine,adder3Blueprint as p} from './adder3-engine.mjs';
import {encodeOperands,carryExit} from './ripple-alu.mjs';
import {equalBits} from './one-barrel-net.mjs';
assert.equal(p.initial.length,102);assert.equal(p.wire.length,306);
let contacts=0,hops=0,cases=0,owes=0;
for(let a=0;a<8;a++)for(let b=0;b<8;b++)for(let seed=1;seed<=10;seed++){
 const m=new Adder3Machine(a,b,seed),r=m.run();
 assert.equal(r.value,a+b);assert.equal(r.a,a);assert.equal(r.carry,Number(a+b>=8));
 assert.ok(equalBits(m.bits,encodeOperands(p,a,(a+b)%8)));
 assert.equal(r.contacts+r.debt,7*r.hops);
 assert.equal(m.cursor,carryExit(r.carry));contacts+=r.contacts;hops+=r.hops;owes+=r.debt;cases++;
}
// Deliberately sever the real carry rail from low to middle cell; the
// implementation must no longer produce the anticipated 1+1 result.
const wire=p.wire.slice(),lo=p.cells[0],hi=p.cells[1];let cuts=0;
for(let s=lo.begin;s<lo.end;s++)for(let o=0;o<3;o++)if(wire[3*s+o]===hi.inputs[1]){wire[3*s+o]=carryExit(0);cuts++;}
assert.ok(cuts>0);const broken=new Adder3Machine(1,1,89,{}, {...p,wire});assert.notEqual(broken.run().value,2);
console.log(JSON.stringify({cases,contacts,hops,owes,cutWires:cuts,sites:p.initial.length,rooms:p.initial.length}));
