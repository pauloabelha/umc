import test from 'node:test';
import assert from 'node:assert/strict';
import {frameRoute} from '../research/vtech/lab/booklet/returns/frame-route.mjs';
import {straightTrack} from '../src/components/straight-track.js';
import {curveTrack} from '../src/components/curve-track.js';
import {ramp} from '../src/components/ramp.js';
const frame=(direction,position,normal)=>({direction,position,normal,up:[0,1,0]});
test('transport composition uses actual frames and definitions, independent of names',()=>{
 const source=frame('output',[1,2,3],[0,0,1]);
 const target=frame('input',[.5,1.9,3.5],[1,0,0]);
 const parts=[straightTrack({length:.4}),curveTrack({radius:.1,turn:90}),ramp({length:.4,drop:.1})];
 const c=frameRoute('route',source,target,parts);
 assert.equal(c.connections.length,2);
 assert.equal(c.instances.length,3);
 assert.deepEqual(c.instances.map(i=>i.component),parts);
 assert.throws(()=>frameRoute('route',source,{...target,position:[.5,1.9,3.51]},parts),/mismatch/);
 assert.throws(()=>frameRoute('route',source,{...target,normal:[-1,0,0]},parts),/mismatch/);
});
test('arbitrary planar orientation and no fabricated frame correction',()=>{
 const n=[Math.SQRT1_2,0,Math.SQRT1_2];
 const s=frame('output',[3,2,1],n);
 const t=frame('input',[3+n[0]*.8,2,1+n[2]*.8],n.map(v=>-v));
 const c=frameRoute('test',s,t,[straightTrack({length:.3}),straightTrack({length:.5})]);
 assert.equal(c.connections.length,1);
 assert.throws(()=>frameRoute('test',{...s,normal:[0,1,0],up:[1,0,0]},t,[straightTrack()]),/mismatch/);
 assert.throws(()=>frameRoute('test',s,t,[]),/Empty/);
});
import {relieveTrackInlet} from '../research/vtech/lab/booklet/compact-room/trim.mjs';
test('explicit modeled seam relief preserves the nominal frame and source geometry',()=>{
 const base=ramp({length:1.2,drop:.025});
 const original=base.physical('t').bodies[0].shape.vertices.slice();
 const trim=relieveTrackInlet(base,.00076);
 assert.deepEqual(trim.ports,base.ports);
 const revised=trim.physical('t').bodies[0].shape.vertices;
 for(let i=0;i<original.length;i++)assert.equal(revised[i],i%3===0&&original[i]===0?.00076:original[i]);
 assert.deepEqual(base.physical('t').bodies[0].shape.vertices,original);
 assert.throws(()=>relieveTrackInlet(base,2),/Invalid inlet relief/);
});
