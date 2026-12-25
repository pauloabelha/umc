import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {CrystalMachine} from './crystal-engine.mjs';
const reg=JSON.parse(readFileSync(new URL('./register-cell.json',import.meta.url)));
const source=readFileSync(new URL('./programs/fibonacci.marbly',import.meta.url),'utf8');
for(let seed=1;seed<=10;seed++){
 const m=new CrystalMachine(reg,source,seed),c=m.cpu;
 assert.equal(c.sites,37568);assert.equal(c.wire.length,112704);
 const graph=JSON.stringify({siteCount:c.sites,exitCount:2,wire:Array.from(c.wire),entries:c.entries});
 assert.equal(createHash('sha256').update(graph).digest('hex'),'de4ae9bb40b9ee467c1cd332b0e7cabb430009f3720557ee31358f6e285aa8aa');
 for(let i=0;i<c.sites;i++)assert.equal(m.layout.cellToSite(...m.layout.cells.subarray(i*3,i*3+3)),i);
 let zooms=0;
 while(m.cursor>=0){m.step();if(m.boundary){assert.ok(m.zoom(seed+300));zooms++;}}
 const o=m.read();assert.equal(m.hops,133420);assert.equal(m.instructions,57);assert.equal(zooms,57);assert.equal(o.B,89);assert.equal(o.A,55);assert.equal(o.C,55);assert.equal(o.D,0);assert.equal(o.mem[13],89);assert.equal(o.halt,true);
 assert.equal(m.native.contacts+m.native.debt,933940);
 assert.equal(m.hits.reduce((a,b)=>a+b,0),m.hops);
 console.log('PASS seed',seed,'57 independently replayed checkpoints;',m.native.contacts,'contacts +',m.native.debt,'debt');
}
