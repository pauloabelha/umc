import assert from 'node:assert/strict';
import {makeCollectorAdder} from './collector-adder-machine.mjs';
import {readFileSync} from 'node:fs';
const original=process.env.PLAN?JSON.parse(readFileSync(process.env.PLAN,'utf8')):makeCollectorAdder(3,5).plan;
let cuts=0,displaced=0;
for(let i=0;i<original.wires.length;i++){
 const plan={...original,wires:original.wires.filter((_,n)=>n!==i)};
 assert.throws(()=>makeCollectorAdder(3,5,{plan}),/Missing, reused or cyclic transport|Unaccounted|Unconnected/);
 cuts++;
}
for(let i=0;i<original.placements.length;i++){
 const plan={...original,placements:original.placements.map((p,n)=>n===i?{...p,position:p.position.map((v,j)=>v+(j===1?.06:0))}:p)};
 assert.throws(()=>makeCollectorAdder(3,5,{plan}));
 displaced++;
}
console.log(JSON.stringify({everySingleWireCutRejected:cuts,everySingleLeafDisplacedRejected:displaced,scope:'model graph and exact frame binding; not fit or mechanics'}));
