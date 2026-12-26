import assert from 'node:assert/strict';
import test from 'node:test';
import {BitFlip} from './bit.mjs';
import {parseMarbleC,compileMarbleC} from '../marblec.mjs';
import {assemble,OP} from '../assemblyc.mjs';
import {crossSL} from '../sl-network.mjs';
import {roomTravel} from '../one-barrel-net.mjs';
import {compileCase,compileMarbleCToMarbly,compileMarblyToUMC,compileUMCToVTech,
  topology,runMarbleC,runMarbly,runUMC,runVTech,compareSourceMarbly,compareImage,
  compareMarblyUMC,compareUMCVTech,verifyLayout,layoutObserver,strategies,schedules} from './harness.mjs';

const cases=BitFlip.cases.map(input=>compileCase(BitFlip,input));
const stacks=strategies.map(strategy=>({strategy,samples:cases.map(c=>{
  const sourceRun=runMarbleC(c.source),marblyRun=runMarbly(c.marbly);
  const umc=compileMarblyToUMC(c.marbly,{strategy}),umcRun=runUMC(umc);
  const native=compileUMCToVTech(umc);
  return {...c,sourceRun,marblyRun,umc,umcRun,native};
})}));
const sample=stacks.find(r=>r.strategy==='shared-alu').samples[0];
const layer1Runs=new Map(),receipts=[];

test('L5 locally: source simulator both states, frame preservation, unsupported syntax rejected',()=>{
  for(const c of cases){
    const ast=parseMarbleC(c.source),source=runMarbleC(c.source);
    assert.deepEqual(ast.body.map(x=>x.tag),['flip','halt']);
    assert.equal(ast.body[0].name,'x');
    assert.deepEqual(source.initial,c.input);
    assert.deepEqual(source.final,{x:1-c.input.x,frame:c.input.frame});
    assert.ok(source.halted);
  }
  assert.throws(()=>runMarbleC('bit x=0; x++; halt();'),/Unsupported/);
});
test('L5→L4: source emission only Marbly and actual independent statement/ISA checkpoints',()=>{
  for(const {samples} of stacks)for(const c of samples){
    assert.equal(c.marbly.schema,'marbly-bit-isa/v1');
    assert.ok(!Object.hasOwn(c.marbly,'rom')&&!Object.hasOwn(c.marbly,'source')&&!Object.hasOwn(c.marbly,'wire'));
    const origin=c.marbly.origins[0][0];
    assert.equal(c.source.slice(origin.start,origin.end),'flip(x);');
    compareSourceMarbly(c.sourceRun,c.marblyRun,c.marbly.variables);
    assert.deepEqual(c.marblyRun.steps,c.expected.checkpoints);
    // Legacy UI still receives the assembled program; the new driver does not use it.
    assert.deepEqual(compileMarbleC(c.source,BitFlip.architecture).program,assemble(c.marbly.architecture,c.marbly.assembly));
  }
  const noFlip={...sample.marbly,assembly:'I0: JMP I1\nI1: HALT'};
  assert.throws(()=>compareSourceMarbly(sample.sourceRun,runMarbly(noFlip),sample.marbly.variables),/Source \/ Marbly data mismatch/);
});
test('L4 locally: exact two-opcode program and architecture simulation; invalid opcode rejected',()=>{
  for(const c of cases){
    assert.deepEqual(assemble(c.marbly.architecture,c.marbly.assembly),[
      {op:OP.TGL,addr:0,lo:1,hi:1},{op:OP.HALT,addr:0,lo:0,hi:0}]);
    assert.equal(c.marbly.assembly,cases[0].marbly.assembly);
  }
  assert.throws(()=>runMarbly({...sample.marbly,assembly:'FLIP 0'}),/Unknown opcode/);
});
test('L4→L3: actual ROM/data image, all copies, immutable topology across load cases',()=>{
  for(const {samples} of stacks){
    const shape=topology(samples[0].umc);
    for(const c of samples){
      compareImage(c.marbly,c.umc);
      assert.deepEqual(topology(c.umc),shape);
      assert.ok(!Object.hasOwn(c.umc,'source')&&!Object.hasOwn(c.umc,'assembly'));
    }
  }
  const changed={...sample.umc,initial:sample.umc.initial.slice()};
  changed.initial[sample.umc.hardware.copies.D0[0]]^=1;
  assert.throws(()=>compareImage(sample.marbly,changed),/Full loaded image mismatch/);
});
test('L3 locally: dimensions and replicas, finite fixed netlist',()=>{
  for(const {samples} of stacks)for(const c of samples){
    assert.equal(c.umc.wire.length,c.umc.initial.length*3);
    assert.equal(c.umc.entries.length,2);
    for(const [name,v] of [['D0',c.input.x],['D1',c.input.frame]])for(const site of c.umc.hardware.copies[name]){
      assert.equal(c.umc.initial[site],v);assert.equal(c.umc.initial[site+1],v);
    }
  }
});
test('L2 locally: exhaustive primitive S/L truth table',()=>{
  for(const input of [0,1])for(const initial of [0,1]){
    const bits=Uint8Array.of(initial),wire=Int32Array.of(-2,-3,-4);
    const e=crossSL(wire,bits,input);
    assert.equal(e.out,input?2:initial);assert.equal(bits[0],1-initial);
    assert.equal(e.next,wire[input?2:initial]);
  }
});
test('L3→L2 and L4→L2: independent UMC traversal, canonical checkpoint and terminal',()=>{
  for(const {samples} of stacks)for(const c of samples)compareMarblyUMC(c.marbly,c.marblyRun,c.umc,c.umcRun);
  const broken={...sample.umc,wire:sample.umc.wire.slice()};
  const e=sample.umcRun.events[0];broken.wire[3*e.site+e.out]=-2;
  const wrong=runUMC(broken);
  assert.throws(()=>compareMarblyUMC(sample.marbly,sample.marblyRun,broken,wrong));
});
test('L1 locally: all six boundary states and two entrances under independent return policies',()=>{
  for(const entrance of [0,1])for(const b of [0,1])for(const debt of [0,1,2])for(const choice of [false,true]){
    const r=roomTravel(entrance,b,debt,()=>choice);
    assert.equal(r.channel,entrance?2:b);assert.equal(r.bit,1-b);
    assert.equal(r.n+r.stage,(entrance?12:2)+debt);
  }
});
test('L2→L1: no source or ISA metadata, independent native HALT and exact full traces',()=>{
  for(const {strategy,samples} of stacks)layer1Runs.set(strategy,samples.map(c=>{
    assert.ok(!Object.hasOwn(c.native,'hardware')&&!Object.hasOwn(c.native,'assembly'));
    assert.notEqual(c.native.wire,c.umc.wire);assert.notEqual(c.native.initial,c.umc.initial);
    return schedules.map(s=>{const r=runVTech(c.native,s);compareUMCVTech(c.umcRun,r);return r;});
  }));
  assert.equal([...layer1Runs.values()].flat(2).length,80);
  const broken={...sample.native,wire:sample.native.wire.slice()};
  const e=sample.umcRun.events[0];broken.wire[3*e.site+e.out]=-2;
  assert.throws(()=>compareUMCVTech(sample.umcRun,runVTech(broken,schedules[0])));
});
test('L0 locally: conditional layout has exact port routes; stock qualification fails closed',()=>{
  for(const {samples} of stacks)for(const c of samples){
    const {gate}=verifyLayout(c.native);
    assert.ok(gate.obligations.some(x=>x.id==='lever'&&x.part===null));
  }
});
test('L1→L0: every native contact maps to exact conditional routes; no engine feedback',()=>{
  for(const {strategy,samples} of stacks){
    const logical=topology(samples[0].umc),{layout,gate}=verifyLayout(samples[0].native);
    const detail=samples.map((c,j)=>{
      const mapped=schedules.map((s,k)=>{
        const observer=layoutObserver(layout,{trace:strategy==='shared-alu'&&j===0&&k===0});
        const actual=runVTech(c.native,s,{observer});
        compareUMCVTech(c.umcRun,actual);
        const expected=layer1Runs.get(strategy)[j][k];
        assert.deepEqual(actual.events,expected.events);
        assert.equal(actual.contacts,actual.mappedContacts);
        const {events,boundaries,...summary}=actual;return summary;
      });
      return {input:c.input,idealCrossings:c.umcRun.events.length,
        boundaries:c.umcRun.boundaries.map(b=>({at:b.at,state:b.state})),schedules:mapped};
    });
    receipts.push({strategy,logical,conditionalNativeSites:gate.counts.nativeLeaves,
      l0:{state:'OPEN',counts:gate.counts,obligations:gate.obligations},samples:detail});
  }
  const {layout}=verifyLayout(sample.native),observer=layoutObserver(layout);
  assert.throws(()=>observer.contact({site:0,who:'control',before:{control:'barrel'},room:{control:'out2'}}),/no static path|lacks static path/);
});
// Anti-cheat negative: a plain NOT has identical continuations and cannot
// detect reversal of old-bit branch selection. Test the actual instruction
// with distinct distinct HALT PCs and a corrupted target table.
test('L4/L3/L2/L1 discriminator: TGL chooses old-bit branch; swapped targets rejected',()=>{
  for(const old of [0,1]){
    const m={schema:'marbly-bit-isa/v1',architecture:{dataBits:2,slots:4},
      assembly:'I0: TGL 0, Z, O\nZ: HALT\nO: HALT\nQ: HALT',initialData:old};
    const ref=runMarbly(m);assert.equal(ref.steps[0].pc,old?2:1);
    assert.equal(ref.steps[0].data,1-old);
    const u=compileMarblyToUMC(m),r=runUMC(u),v=compileUMCToVTech(u);
    compareMarblyUMC(m,ref,u,r);compareUMCVTech(r,runVTech(v,schedules[0]));
    const wrong=compileMarblyToUMC({...m,assembly:m.assembly.replace('0, Z, O','0, O, Z')});
    const bad=runUMC(wrong);
    assert.notEqual(bad.boundaries[0].state.pc,ref.steps[0].pc);
    assert.throws(()=>compareMarblyUMC(m,ref,wrong,bad));
  }
});
test('receipt: explicit tradeoff, not global optimality',()=>{
  const result=receipts.map(r=>({strategy:r.strategy,sites:r.logical.sites,
    conditionalNativeSites:r.conditionalNativeSites,minCrossings:Math.min(...r.samples.map(s=>s.idealCrossings)),
    maxCrossings:Math.max(...r.samples.map(s=>s.idealCrossings)),
    scheduleRuns:r.samples.flatMap(s=>s.schedules).length,l0:r.l0.state}));
  assert.equal(Math.min(...result.map(x=>x.sites)),136);
  console.log('SLICE_RECEIPT '+JSON.stringify({id:BitFlip.id,isa:'Marbly bit ISA (not Marbly-8)',results:result,detail:receipts}));
});
