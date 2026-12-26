// Infrastructure for per-circuit tests. Compilers and engines are separate;
// only this test harness sees more than one representation at a time.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {assemble,encodeProgram,decodeProgram} from '../assemblyc.mjs';
import {loadCPUImage} from '../bit-cpu.mjs';
import {compareCrossing,equalBits} from '../one-barrel-net.mjs';
import {nativeEventPath} from '../room-topology.mjs';
import {compileMarbleCToMarbly} from './compilers/marblec-to-marbly.mjs';
import {compileMarblyToUMC} from './compilers/marbly-to-umc.mjs';
import {compileUMCToVTech,compileVTechGeometry} from './compilers/umc-to-vtech.mjs';
import {runMarbleC} from './engines/marblec.mjs';
import {runMarbly} from './engines/marbly.mjs';
import {runUMC} from './engines/umc.mjs';
import {runVTech} from './engines/vtech.mjs';

export {compileMarbleCToMarbly,compileMarblyToUMC,compileUMCToVTech,compileVTechGeometry,
  runMarbleC,runMarbly,runUMC,runVTech};
export const strategies=Object.freeze(['replicated','caller-return','shared-alu','shared-decode']);
export const schedules=Object.freeze([
  {seed:7,priority:'control',idle:'hold'},
  {seed:11,priority:'helper',idle:'drain'},
  {seed:6517,priority:'random',idle:'random'},
  {seed:78343,priority:'random',idle:'hold'},
  {seed:281117,priority:'random',idle:'random'}
]);
const hash=bytes=>createHash('sha256').update(bytes).digest('hex');
export function topology(umc) {
  const wires=Buffer.alloc(umc.wire.length*4);
  umc.wire.forEach((v,i)=>wires.writeInt32LE(v,4*i));
  return {sites:umc.initial.length,wires:umc.wire.length,
    wireSha256:hash(wires),entries:umc.entries.slice()};
}
export function compileCase(spec,input) {
  const source=spec.source(input),expected=spec.expected(input);
  const marbly=compileMarbleCToMarbly(source,spec.architecture);
  return {source,expected,marbly,input};
}

// Boundary L5→L4: independent executions. The projection is a test
// observer; the source evaluator never participates in compilation.
export function compareSourceMarbly(sourceRun,marblyRun,allocation) {
  const encode=state=>Object.entries(allocation).reduce((a,[name,v])=>a+state[name]*2**v.offset,0);
  assert.equal(sourceRun.steps.length,marblyRun.steps.length,'This slice maps statements one-to-one');
  sourceRun.steps.forEach((s,i)=>{
    assert.equal(encode(s.state),marblyRun.steps[i].data,'Source / Marbly data mismatch');
    assert.equal(s.halted,marblyRun.steps[i].halt,'Source / Marbly halt mismatch');
  });
}
// Boundary L4→L3: check every static encoded ROM/data replica, not only
// the eventual answer. The hardware receives no source AST.
export function compareImage(marbly,umc) {
  const program=assemble(marbly.architecture,marbly.assembly);
  const rom=encodeProgram(marbly.architecture,program);
  assert.deepEqual(decodeProgram(marbly.architecture,rom),program);
  assert.deepEqual(umc.initial,loadCPUImage(umc.hardware,rom,marbly.initialData),'Full loaded image mismatch');
  return rom;
}
// Boundary L3→L2: actual checkpoint state equals architectural result;
// all hidden storage and ROM replicas return to their canonical pattern.
export function compareMarblyUMC(marbly,marblyRun,umc,umcRun) {
  const rom=compareImage(marbly,umc);
  assert.equal(marblyRun.steps.length,umcRun.boundaries.length);
  umcRun.boundaries.forEach((b,i)=>{
    const expected=marblyRun.steps[i];
    assert.deepEqual(b.state,expected,'Marbly / UMC checkpoint mismatch');
    assert.deepEqual(b.bits,loadCPUImage(umc.hardware,rom,expected.data),'UMC ready/ROM/frame mismatch');
  });
}
export function compareUMCVTech(ideal,native) {
  assert.equal(ideal.cursor,native.cursor);
  assert.equal(ideal.events.length,native.events.length,'Native / UMC trace length mismatch');
  ideal.events.forEach((e,i)=>compareCrossing(e,native.events[i]));
  assert.equal(ideal.boundaries.length,native.boundaries.length);
  ideal.boundaries.forEach((b,i)=>{
    const x=native.boundaries[i];
    assert.equal(x.at,b.at);assert.equal(x.cursor,b.cursor);
    assert.ok(equalBits(x.bits,b.bits),'L1 full retained store differs');
  });
  assert.equal(native.contacts+native.debt,native.baseCost);
}
export function verifyLayout(native) {
  const {layout,gate}=compileVTechGeometry(native),g=layout.global;
  const terminals=[...new Set(native.wire.filter(x=>x<0))];
  for(let s=0;s<layout.roomCount;s++)for(let o=0;o<3;o++){
    const chain=g.chain(s,o),dest=native.wire[s*3+o];
    const target=dest<0?2*g.n+terminals.indexOf(dest):dest;
    assert.equal(g.srcX[chain[0]],layout.roomSocket(s,2+o)[0]);
    assert.equal(g.dstX[chain.at(-1)],g.portX(target));
    if(dest>=0)assert.equal(g.dstX[chain.at(-1)],layout.roomSocket(dest>>1,dest&1)[0]);
  }
  assert.equal(gate.counts.idealSwitches,gate.counts.barrelSites);
  assert.equal(gate.counts.nativeLeaves,7*layout.roomCount);
  assert.equal(gate.physicalReady,false,'Do not silently qualify stock geometry');
  assert.equal(gate.staticStockFitReady,false);
  assert.equal(gate.counts.fittedStockParts,null);
  assert.ok(gate.obligations.length>0);
  return {layout,gate};
}
export function layoutObserver(layout,{trace=false}={}) {
  let mappedContacts=0,mappedLocalRoutes=0,mappedGlobalRoutes=0;
  const partCounts={},contacts=[],crossings=[];
  return {
    contact(event){
      assert.ok(Number.isInteger(event.site)&&event.site>=0&&event.site<layout.roomCount);
      const route=nativeEventPath(layout.room,event);
      assert.ok(route.length>0&&route.every(id=>id>=0&&id<layout.room.routes.length),'Missing local path');
      mappedContacts++;mappedLocalRoutes+=route.length;
      partCounts[event.part]=(partCounts[event.part]??0)+1;
      if(trace)contacts.push({...event,localRouteIds:route});
    },
    crossing(event){
      const chain=layout.global.chain(event.site,event.out);
      assert.ok(chain.length);mappedGlobalRoutes+=chain.length;
      if(trace)crossings.push({...event,globalRouteIds:chain});
    },
    receipt(){
      return {mappedContacts,mappedLocalRoutes,mappedGlobalRoutes,partCounts,
        ...(trace?{trace:{contacts,crossings}}:{})};
    }
  };
}
