// Ten distinct, predeclared lateral shifts at the inlet. The result checker
// is the same collision-based curriculum contract. Do not tune after result.
import {createLesson,lessons} from './curriculum.mjs';
const offsets=Array.from({length:10},(_,i)=>(2*i-9)*.0002);
for(const s of lessons.filter(s=>s.kind!=='blocked'&&(process.argv.includes('--counter')?s.kind==='counter':s.kind!=='counter')))for(const a of s.kind==='route'||s.kind==='counter'||s.id==='t-gate'||s.id==='toggle-loop'?[0,1]:[0])for(const b of (s.kind==='route'&&s.id!=='not')||s.kind==='counter'?[0,1]:[0])for(const [trial,trialOffset] of offsets.entries()){
 const r=await createLesson(s.id,{a,b,mode:'physical',trialOffset});
 for(let i=0;i<18000&&r.verdict==='running';i++)await r.step();
 console.log(JSON.stringify({id:s.id,a,b,trial,trialOffset,verdict:r.verdict,time:r.state.current.time,logs:r.logs}));
 await r.dispose();
}
