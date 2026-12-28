// Run from the booklet directory with Node 24. See PROTOCOL.md before changing thresholds.
import assert from 'node:assert/strict';
import {assemblies,createSemantics} from './assembly.mjs';
import {createPhysical} from './physical.mjs';
import {roomStart,roomTick} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {m03CollectorModel} from '../../m03-t10-model.mjs';

const release=roomTick(roomStart(1,1,0),false);
assert.equal(release.who,'both');
const bowl=m03CollectorModel();
let drops=0, completed=0, physicalFailures=0, cuts=0;
async function stream(name, requests, options={}) {
  const sem=createSemantics(name,options.cut), rig=await createPhysical(name,options);
  const rows=[];
  try {
    for (const [material,inlet='in'] of requests) {
      for (const model of [sem,rig]) {
        model.drop(material,inlet);
        assert.throws(()=>model.drop(material,inlet),/Not ready/);
        while(model.status==='running')model.step();
      }
      const semantic=sem.history.at(-1), physical=rig.history.at(-1);
      rows.push({semantic,physical});
      if (options.cut) {
        if (semantic.status==='waiting') { assert.equal(physical.status,'waiting'); continue }
        assert.equal(semantic.status,'fail');
        assert.equal(physical.status,'fail');
        cuts++;
        break;
      }
      if (options.fieldOff) {
        assert.equal(semantic.exit,'control');
        assert.equal(physical.exit,'helper');
        assert.equal(physical.status,'fail');
        break;
      }
      drops++;
      if (name==='merge') {
        const ref=bowl.semantic({input:inlet,marble:{id:material}});
        assert.equal(semantic.exit,ref.output);
        assert.deepEqual(semantic.balls,[ref.marble.id]);
      } else if (name==='magnetic') {
        const ref=roomTick(release.room,material==='B');
        assert.equal(semantic.exit,ref.who);
      } else if (sem.waiting) {
        assert.equal(sem.waiting,material);
        assert.throws(()=>sem.drop(material),/other material/);
      } else {
        assert.equal(semantic.exit,'out');
        assert.deepEqual(semantic.balls.toSorted(),['B','C']);
      }
      if (physical.status==='fail') {physicalFailures++;break}
      assert.equal(semantic.status,physical.status);
      assert.equal(semantic.exit,physical.exit??null);
      assert.equal(sem.waiting,rig.waiting);
      if (physical.status==='pass')completed++;
    }
  } finally {
    console.log(JSON.stringify({name,requests,options,rows,trace:sem.history}));
    rig.dispose();
  }
}

const merge=[['B','left'],['C','right'],['C','left'],['B','right']];
await stream('merge',[...merge,...merge]);
for (const order of ['BCCB','CBBC']) await stream('barrel',[...order]);
for (let i=0;i<16;i++) await stream('magnetic',[...i.toString(2).padStart(4,'0').replaceAll('0','B').replaceAll('1','C')]);
for (const [name,board] of Object.entries(assemblies)) {
  for (const {from,to} of board.edges) {
    const inputs=name==='merge'?[['C',from.includes('left')?'left':'right']]:name==='barrel'?['B','C']:[to==='X/far.in'?'C':'B'];
    await stream(name,inputs,{cut:from});
  }
}
await stream('magnetic',['C'],{fieldOff:true});
console.error({drops,completed,physicalFailures,cuts});
assert.equal(cuts,5);
assert.equal(physicalFailures,0);
