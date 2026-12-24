import {initPhysics,createLab,DT} from './physics.mjs';
import {writeFileSync} from 'node:fs';
await initPhysics();
let results=[];
for(const brokenTrack of [false,true])for(const material of ['ordinary','metal'])for(const offset of [-.09,0,.09]){
 const l=createLab('track',{brokenTrack});l.drop(material,0,offset);for(let i=0;i<8/DT;i++)l.step();
 const b=l.balls[0],rec={brokenTrack,material,offset,pass:brokenTrack?!b.out&&b.failure:b.seen&&b.out&&!b.escaped,position:b.body.translation(),events:l.events};results.push(rec);console.log(JSON.stringify(rec));l.free();
}
writeFileSync(new URL('./track-results.json',import.meta.url),JSON.stringify(results,null,2));
if(results.some(r=>!r.pass))process.exitCode=1;
