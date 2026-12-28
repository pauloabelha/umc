// End-to-end repeated operations on every declared input. First execution
// and relaunch use the same live CPU, rockers, helpers and connection graph.
// The checker is the only consumer of both sides of a refinement.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {lessons, newRun} from '../model.mjs';
import {upperTraces} from '../reader-model.mjs';
import {compileRockerNet, RockerNet} from '../rocker-net.mjs';
import {LeafNet} from './leaf-net.mjs';
import {OneBarrelNet,compareCrossing,equalBits} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {sourceTrace} from '../../../papers/umc-course/source-trace-audit/reference.mjs';
import {checkTrace} from '../../../papers/umc-course/source-trace-audit/checker.mjs';
import {
  schedules, verifyLayout, runUMC, compareMarblyUMC, topology
} from '../../../papers/umc-course/engine/vertical-slices/harness.mjs';

const policies = schedules.slice(0,3);
const totals = {inputs:0,chains:0,admissions:0,sourcePartitions:0,sourceChecks:0,
  instructions:0,crossings:0,contacts:0,debt:0,cuts:0,physicalReady:0};
const audits = [];
const fingerprint = bits => createHash('sha256').update(bits).digest('hex');
const frame = n => ({calls:n.calls,contacts:n.contacts,debt:n.debt,
  bits:n.bits.slice(),stages:n.stages.slice()});

function programReference(r, repetition) {
  const {m,u,net} = r;
  const {source,isa} = upperTraces(r);
  assert.equal(isa[0].data,m.initialData);
  assert.ok(source.at(-1).halted);
  totals.sourceChecks++;
  if (r.lesson.id==='jump') {
    assert.deepEqual(source.map(e=>e.statement),['initial','goto','halt']);
    assert.match(isa[1].instruction,/JMP/);
    assert.equal(isa[1].data,m.initialData);
    assert.equal(isa[2].halt,true);
  } else if (!repetition) {
    const t = sourceTrace(m.source,m.architecture);
    assert.ok(checkTrace(t,m,r.reference).unique);
    totals.sourcePartitions++;
  }
  // Read the actual retained frame as the independent UMC replay's start.
  // compareMarblyUMC checks the ROM, data and every scratch site against
  // an independently loaded canonical image at every instruction boundary.
  const actual = {...u,initial:net.bits.slice()};
  const ideal = runUMC(actual,{limit:100000});
  compareMarblyUMC(m,r.reference,actual,ideal);
  return ideal;
}

// Prefix replay is unnecessary for this intervention. The witness is the
// reachable pre-state on the first use of the selected wire. Change exactly
// that edge in a fresh copy and require failure on that very crossing.
function cut(r, shadow, crossing) {
  const edge = 3*crossing.site+crossing.out;
  const wire = r.n.wire.slice();
  const ordinary = r.net instanceof RockerNet;
  if (ordinary) {
    // The unused terminal is a permanent fault sink for these boards.
    wire[edge]=-4;
    const broken = new RockerNet(compileRockerNet({...r.n,wire,
      initial:shadow.bits,entry:shadow.cursor}));
    assert.equal(broken.step().next,-4);
    assert.notEqual(crossing.next,-4);
  } else {
    const broken = LeafNet.restore(wire,shadow.snapshot(),{
      ...policies[0],terminalCount:shadow.terminalCount,roomTemplate:r.n.roomTemplate
    });
    assert.ok(broken instanceof LeafNet);
    wire[edge]=-1;
    assert.throws(()=>broken.step(),{message:'Disconnected room exit '+crossing.site+'.'+crossing.out});
  }
  totals.cuts++;
  return [edge, crossing.next, r.input, r.net.calls, ordinary ? 'fault' : 'disconnected'];
}

for (const lesson of lessons) {
  const cuts = new Map(), rows = [];
  const audit = {id:lesson.id,rows};
  totals.inputs+=lesson.inputs.length;
  for (const input of lesson.inputs) for (const [policy,schedule] of policies.entries()) {
    const r = newRun(lesson,input,schedule);
    const {net,n} = r;
    assert.throws(()=>r.admit());
    const ordinary = net instanceof RockerNet;
    if (lesson.direct) assert.ok(!r.m && !r.reference);
    else {
      assert.ok(net instanceof LeafNet);
      if (!rows.length) {
        const {gate} = verifyLayout(n);
        audit.open = gate.obligations.map(o=>o.id);
        audit.stockFit = gate.staticStockFitReady;
        totals.physicalReady += Number(gate.physicalReady);
        audit.wiring = topology(r.u).wireSha256;
      }
      assert.equal(topology(r.u).wireSha256,audit.wiring);
    }
    // A second, pinned room interpreter supplies independent state and
    // first-exit potential for every schedule, including idle transitions.
    const shadow = ordinary ? new RockerNet(compileRockerNet(n)) :
      new OneBarrelNet(n.wire.slice(),n.initial,n.entry,
        {...schedule,terminalCount:n.terminalCount??2});
    const row = {input,policy,passes:[]};
    const cyclic = ['loop','counter','shared'].includes(lesson.direct);
    const count = !lesson.direct || cyclic ? 2 : 12;
    const flipOp = lesson.direct==='fixed-counter' ? 'decjz' : 'dec';
    for (let k=0; k<count; k++) {
      const op = !input[1] || k%4<2 ? input[1] : input[1]==='inc' ? flipOp : 'inc';
      const before = frame(net);
      if (k) {
        r.admit(op);
        assert.equal(r.net,net);
        assert.deepEqual(frame(net),before);
        if (cyclic) assert.equal(shadow.cursor,net.cursor);
        else shadow.cursor=net.cursor;
      }
      const ideal = lesson.direct ? null : programReference(r,k);
      const pass = {entry:net.cursor,op,states:[]};
      let steps = 0;
      while (!r.done) {
        const prior = r.checkpoints, lap = r.laps;
        const {crossing,events} = r.step();
        if (ideal) compareCrossing(ideal.events[steps],crossing);
        const edge = 3*crossing.site+crossing.out;
        if (!policy && !cuts.has(edge)) cuts.set(edge,cut(r,shadow,crossing));
        compareCrossing(shadow.step(),crossing);
        assert.ok(equalBits(shadow.bits,net.bits));
        assert.ok(equalBits(shadow.stages,net.stages));
        assert.equal(shadow.contacts,net.contacts);
        if (process.argv.includes('--events')) {
          process.stderr.write(JSON.stringify([lesson.id,input,policy,k,steps,crossing,events])+'\n');
        }
        steps++;
        if (prior!==r.checkpoints || lap!==r.laps) {
          if (ideal) {
            const f=ideal.boundaries[prior];
            assert.equal(f.at,steps);
            assert.ok(equalBits(f.bits,net.bits));
            totals.instructions++;
          }
          pass.states.push([net.cursor,r.observed.data,steps,
            net.contacts-before.contacts,net.debt]);
        }
      }
      if (ideal) {
        assert.equal(steps,ideal.events.length);
        assert.equal(net.cursor,-2);
        assert.equal(r.checkpoints,ideal.boundaries.length);
      } else assert.equal(pass.states.length,cyclic?12:1);
      net.balance();
      pass.retained = lesson.direct ? [...net.bits] : fingerprint(net.bits);
      pass.pending = [...net.pending??[]].map(i=>[i,net.stages[i]]);
      row.passes.push(pass);
      totals.admissions++;
    }
    rows.push(row);
    totals.chains++;
    totals.contacts+=net.contacts;
    totals.crossings+=net.calls;
    totals.debt+=net.debt;
  }
  audit.cuts=[...cuts.values()];
  audits.push(audit);
}
console.log(JSON.stringify({policies,totals,
  states:['cursor','observed data','crossings since entry','contacts since entry','debt at boundary'],
  cuts:['wire index','destination','input','first crossing (one-based)','failure'],
  audits}));
