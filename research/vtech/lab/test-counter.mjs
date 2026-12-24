import {createCounterLesson} from './counter-run.mjs';
import {writeFileSync} from 'node:fs';
const results=[];
for(const cut of [false,true])for(const a of [0,1])for(const b of [0,1]){
 const r=await createCounterLesson({id:'two-bit-counter',title:'Two-bit counter',kind:'assembly'},{a,b,cut});
 for(let i=0;i<15000&&r.verdict==='running';i++)await r.step();
 const result={a,b,cut,verdict:r.verdict,time:r.state.current.time,count:r.state.current.laps,logs:r.logs};results.push(result);console.log(JSON.stringify({...result,logs:undefined}));await r.dispose();writeFileSync(new URL('./counter-new-results.json',import.meta.url),JSON.stringify(results,null,2));
 if(cut?(result.verdict!=='fail'||result.count>=2):(result.verdict!=='pass'||result.count!==8))throw Error('Unexpected counter outcome');
}
