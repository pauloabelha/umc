import {makeCounterFixture} from './counter-fixture.mjs';
import {physicalWorld} from '../../../src/backends/physical.js';
import {experimentScene} from '../../../src/simulator/catalog.js';
const hz=960;
const word=s=>s.mechanisms.reduce((v,m)=>v+(m.rotation[2]*Math.sign(m.rotation[3])>0?(m.id==='bit-0/rocker'?1:2):0),0);
const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
function crossing(a,b,p){const x=sub(a.position,p.position),y=sub(b.position,p.position),d=dot(x,p.normal),e=dot(y,p.normal);if(!(d<0&&e>=0))return null;const f=-d/(e-d),offset=x.map((v,i)=>v+f*(y[i]-v));if(Math.abs(offset[2])>=.018||offset[1]<=.004||offset[1]>=.035)return null;return offset;}
export async function createCounterLesson(spec,{a=0,b=0,cut=false,trialOffset=0}={}){
 const initial=2*b+a,exp=makeCounterFixture(initial,cut?'return-cut':'intact'),world=await physicalWorld(exp.circuit,{timestep:1/hz});const p0=exp.circuit.port('bit-0','in'),side=[-p0.normal[2],0,p0.normal[0]];exp.marble.position=exp.marble.position.map((v,i)=>v+trialOffset*side[i]);world.addMarble(exp.marble);
 let prev=world.snapshot(exp.marble.id),state,verdict='running',tick=0,count=0,lastExit=0,readers=0,active='bit-0',lastWord=initial,expectedLane=null;
 const logs=[{t:0,what:'Single physical launch',states:{'bit-0':a?'right':'left','bit-1':b?'right':'left'}}];
 const snap=()=>({current:{...prev,component:active,laps:count},componentStates:Object.fromEntries(prev.mechanisms.map(m=>[m.id.split('/')[0],m.rotation[2]*Math.sign(m.rotation[3])>0?'right':'left']))});
 state=snap();
 const emit=(what,data={})=>logs.push({t:prev.time,what,...data});
 function fail(message){verdict='fail';emit('FAIL · '+message);}
 function stepOne(){world.step();tick++;let now=world.snapshot(exp.marble.id),value=word(now);
   if(value!==lastWord){logs.push({t:now.time,what:'Observed rocker change',states:{'bit-0':value&1?'right':'left','bit-1':value&2?'right':'left'}});lastWord=value;}
   for(const [name,p] of exp.ports){if(prev.position[0]<=p.position[0]||now.position[0]>p.position[0])continue;const offset=crossing(prev,now,p);if(!offset)continue;active=name;logs.push({t:now.time,what:'Physical port crossing',from:'counter',to:name,position:now.position,velocity:now.velocity});
     if(['low','high-left','high-right'].includes(name))expectedLane=name;
     if(name==='collector'){
       const old=(initial+count)%4,expected=(old+1)%4,lane=old%2===0?'low':old===1?'high-left':'high-right';count++;lastExit=tick;
       logs.push({t:now.time,what:'Completed increment '+count,value:String(value),states:{'bit-0':value&1?'right':'left','bit-1':value&2?'right':'left'}});
       if(value!==expected||expectedLane!==lane||readers!==count-1){prev=now;fail('Wrong word, lane or reader count');return;}
       expectedLane=null;
     }
   }
   // Incoming low reader crossing, with the original aperture conditions.
   const p=exp.reader.position,d=prev.position[2]-p[2],e=now.position[2]-p[2];
   if(d<0&&e>=0){const f=-d/(e-d),off=prev.position.map((v,i)=>v+f*(now.position[i]-v)-p[i]);if(Math.abs(off[0])<.015&&off[1]>.004&&off[1]<.025&&now.velocity[2]>0){if(count>0){readers++;active='bit-0';logs.push({t:now.time,what:'Same marble returned to reader',position:now.position});}}}
   prev=now;
   if(!now.position.every(Number.isFinite)||now.position[1]<-.65){fail('Marble fell from circuit');return;}
   if(count>0&&tick===lastExit+hz/4){if(value!==(initial+count)%4){fail('Word changed during hold');return;}emit('250 ms retained-state hold',{value:String(value)});if(count===8){verdict='pass';emit('PASS · eight increments, seven physical returns, two full cycles');}}
   if(tick-lastExit>=48*hz&&verdict==='running')fail('No collector crossing within 48 simulation seconds');
 }
 return {spec,exp,scene:experimentScene(exp),logs,get state(){return state},get verdict(){return verdict},async step(){if(verdict!=='running')return state;for(let i=0;i<16&&verdict==='running';i++)stepOne();state=snap();return state;},async dispose(){world.dispose();}};
}
