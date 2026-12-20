import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {createSession} from '../src/simulator/session.js';
import {makeExperiment} from '../src/simulator/catalog.js';

// Independent evidence comparison only: the runner does not receive this data.
const baseline=JSON.parse(gunzipSync(readFileSync(new URL(
  '../research/shared-toggle/counter-sustained-return/matrix/0-960-intact.json.gz',import.meta.url))));
const session=await createSession(makeExperiment({component:'two-bit-counter-physical'}),'cpu');
const events=[];
let result=null;
try{
  for(let i=0;i<180*60;i++){
    const snapshot=await session.step(), c=snapshot.current.counter;
    assert.equal(snapshot.current.id,'counter-ball');
    if(c?.completed>events.length){
      const e=c.events.at(-1), expected=baseline.completions[events.length];
      assert.equal(e.kind,'completed');
      assert.equal(e.time,expected.timeBracket[1]);
      assert.equal(Number.parseInt(e.word,2),expected.word);
      events.push(e);
    }
    if(snapshot.result){result=snapshot.result;assert.equal(c.reentries,7);break;}
  }
  assert.equal(result?.status,'exited');
  assert.equal(events.length,8);
  console.log(JSON.stringify({events,result,physicalMode:'cpu',fixedSolverHz:960,referenceIdentical:true},null,2));
}finally{await session.dispose();}
