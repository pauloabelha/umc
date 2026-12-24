import assert from 'node:assert/strict';
import {createLesson,lessons} from './curriculum.mjs';
for(const l of lessons.filter(l=>l.kind!=='blocked')){
 for(const a of [0,1])for(const b of [0,1]){
  const run=await createLesson(l.id,{mode:'semantic',a,b});
  let steps=0;
  while(run.verdict==='running'&&steps++<1200)await run.step();
  assert.equal(run.verdict,'pass',JSON.stringify({id:l.id,a,b,logs:run.logs.slice(-4)}));
  console.log(l.id,a,b,steps,run.verdict);
  await run.dispose();
 }
}
