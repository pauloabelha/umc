import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {CrystalMachine} from './crystal-engine.mjs';
import {hierarchicalVTechLayout} from './hierarchical-vtech-layout.mjs';
import {connectionSegments} from './compact-top-plan.mjs';
const m=new CrystalMachine(JSON.parse(readFileSync(new URL('./register-cell.json',import.meta.url))),readFileSync(new URL('./programs/fibonacci.marbly',import.meta.url),'utf8'));
const l=hierarchicalVTechLayout(m.cpu),g=l.global,term=[...new Set(m.cpu.wire.filter(v=>v<0))];
const ext=new Set();
for(let s=0;s<l.roomCount;s++){
 for(let p=0;p<5;p++){const [x,y,z]=l.roomSocket(s,p);assert.equal(y,0);assert.equal(z,0);assert.ok(!ext.has(x));ext.add(x);}
 for(let e=0;e<3;e++){const chain=g.chain(s,e),d=m.cpu.wire[s*3+e],t=d<0?2*m.cpu.sites+term.indexOf(d):d;
 assert.equal(g.srcX[chain[0]],l.roomSocket(s,2+e)[0]);assert.equal(g.dstX[chain.at(-1)],g.portX(t));
 if(d>=0)assert.equal(g.dstX[chain.at(-1)],l.roomSocket(d>>1,d&1)[0]);
 for(const seg of connectionSegments(g,s,e)){assert.ok(seg.from[2]>=0&&seg.to[2]>=0);}
 }
}
for(const r of l.room.routes)for(const seg of r.segments){const a=l.worldPoint(0,seg.from),b=l.worldPoint(0,seg.to);assert.ok(a[2]<=0&&b[2]<=0);assert.ok(a[0]<l.stride&&b[0]<l.stride);assert.ok(!ext.has(a[0])&&!ext.has(b[0]));}
assert.equal(l.localTransportRuns,751360);assert.equal(l.localMergeCount,187840);
console.log('PASS',l.roomCount,'room placements; native leaves',l.nativeLeaves,'local/global transport runs',l.localTransportRuns,l.globalTransportRuns,'global bounds',l.globalBounds);
