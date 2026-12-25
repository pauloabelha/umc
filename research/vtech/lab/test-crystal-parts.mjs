import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {CrystalMachine} from './crystal-engine.mjs';
import {roleParts,nativeId,decodeNative,roleIndex,partSource,partColor,partBoxes} from './crystal-parts.mjs';
const reg=JSON.parse(readFileSync(new URL('./register-cell.json',import.meta.url)));
const src=readFileSync(new URL('./programs/fibonacci.marbly',import.meta.url),'utf8');
const m=new CrystalMachine(reg,src);
assert.equal(roleParts.length,7);
assert.equal(new Set(roleParts.map(r=>r.id)).size,7);
assert.equal(new Set(roleParts.map(r=>r.x+3*r.z)).size,7);
for(let s=0;s<m.cpu.sites;s++)for(let r=0;r<7;r++)assert.deepEqual(decodeNative(nativeId(s,r),m.cpu.sites),{room:s,role:r});
assert.equal(decodeNative(262976,m.cpu.sites),null);
assert.equal(roleIndex('phase','control'),2);assert.equal(roleIndex('phase','helper'),3);assert.equal(roleIndex('mouth','control'),4);
assert.equal(roleIndex('out0','control'),-1);
assert.equal(roleParts.filter(r=>r.stock==='M-18').length,1);
assert.equal(roleParts.filter(r=>r.stock==='M-56').length,3);
assert.equal(roleParts.filter(r=>r.stock===null).length,3);
assert.notEqual(partColor(roleParts[4],0),partColor(roleParts[4],1));
for(const r of roleParts){assert.ok(partSource(r));assert.ok(partBoxes[r.kind].length>0);}
let n=0;while(m.cursor>=0){m.step();for(const event of m.roomEvents){assert.ok(event.site>=0&&event.site<m.cpu.sites);n++;}}
assert.equal(m.read().B,89);assert.equal(m.hops,133420);assert.equal(m.instructions,57);assert.equal(n,m.native.contacts);
console.log('PASS 262,976 bijective native part IDs; one barrel, three sorters, three levers; 133,420 ideal hops and',n,'native event records; B=89.');
