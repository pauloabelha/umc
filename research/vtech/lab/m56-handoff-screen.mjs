// New explicitly provisional source-oriented B02/B05/T04 guide hypothesis.
// Freeze both material acceptance gates before executing all ten offsets.
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH} from './catalog.mjs';
await initPhysics();
const variant=process.argv.includes('--clearance')?'clearance':true;
const offsets=Array.from({length:10},(_,i)=>-.09+.02*i);
for(const [material,field] of [['ordinary',6],['metal',6],['metal',0]])for(const [trial,offset] of offsets.entries()){
 const l=createLab('m56',{sourceHandoff:variant});l.field=field;l.drop(material,.35+offset*.2,offset);let prev=null,visits=[],samples=[];
 const position=()=>Object.values(l.balls[0].body.translation()).map(v=>v/PITCH);
 for(let i=0;i<4/DT;i++){
  l.step();const p=position(),vel=Object.values(l.balls[0].body.linvel());
  if(i%8===0&&i<=600)samples.push({t:l.time,p,vel});
  if(prev){
   // Real modeled port planes and center aperture, transverse within channel.
   if(prev[0]>-1.45&&p[0]<=-1.45){const f=(prev[0]+1.45)/(prev[0]-p[0]),y=prev[1]+f*(p[1]-prev[1]),z=prev[2]+f*(p[2]-prev[2]);if(y>1.005&&y<1.36&&Math.abs(z+1.78)<.25)visits.push({port:'T17-near',t:l.time});}
   if(prev[2]<1.2&&p[2]>=1.2){const f=(1.2-prev[2])/(p[2]-prev[2]),x=prev[0]+f*(p[0]-prev[0]),y=prev[1]+f*(p[1]-prev[1]);if(Math.abs(x-2.57)<.25&&y>2.155&&y<2.51)visits.push({port:'T04-far',t:l.time});}
  }
  prev=p;
 }
 const expected=material==='metal'&&field?'T04-far':'T17-near',pass=visits.length===1&&visits[0].port===expected;
 console.log(JSON.stringify({variant,trial,offset,material,field,expected,pass,visits,ports:l.ports,events:l.events,samples}));l.free();
}
