import {createLesson,lessons} from './curriculum.mjs';
import {writeFileSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
const results=[];
for(const s of lessons.filter(s=>s.kind!=='blocked'&&s.kind!=='counter'))for(const a of s.kind==='route'||s.id==='t-gate'||s.id==='toggle-loop'?[0,1]:[0])for(const b of s.kind==='route'&&s.id!=='not'?[0,1]:[0]){
 const r=await createLesson(s.id,{a,b});
 for(let i=0;i<18000&&r.verdict==='running';i++)await r.step();
 const rec={id:s.id,a,b,verdict:r.verdict,time:r.state.current.time,logs:r.logs};results.push(rec);console.log(JSON.stringify({...rec,logs:undefined}));
 await r.dispose();writeFileSync(new URL('./curriculum-results.json',import.meta.url),JSON.stringify(results.map(({logs,...rec})=>({...rec,eventCount:logs.length})),null,2));writeFileSync(new URL('./curriculum-traces.json.gz',import.meta.url),gzipSync(JSON.stringify(results,null,2)));
}
if(results.some(r=>r.verdict!=='pass'))process.exitCode=1;
