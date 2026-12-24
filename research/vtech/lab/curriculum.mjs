import {makeExperiment,experimentScene} from '../../../src/simulator/catalog.js';
import {createSession} from '../../../src/simulator/session.js';
import {makeLogicExperiment} from '../../../src/logic/circuit.js';
import {createLogicSession} from '../../../src/logic/session.js';
import {makeCounterFixture} from './counter-fixture.mjs';
import {registerValue} from '../../../src/machine/increment-register.js';

export const lessons=[
 {id:'two-tracks',title:'Connected rails',desc:'One marble crosses two connected tracks. Explicit launch fixture supplies momentum.',kind:'assembly',laps:0},
 {id:'closed-loop',title:'Simple loop',desc:'A powered wheel restores height. Every return is observed at a real port.',kind:'assembly',laps:3},
 {id:'t-gate',title:'Retained bit',desc:'A passive custom rocker is struck by the marble. The output and final angle must agree.',kind:'assembly',laps:0},
 {id:'toggle-loop',title:'One-bit loop',desc:'One circulating marble changes the same physical bit every lap.',kind:'assembly',laps:3},
 ...['not','and','or','nand','xor','half-adder'].map(id=>({id,title:id==='half-adder'?'Half adder':id.toUpperCase(),desc:'Input positions are preset static routing pieces. This is a routing truth-table demonstration, not reusable shared memory.',kind:'route',laps:1})),
 {id:'two-bit-carry',title:'Two-bit carry',desc:'01 → 10 through a contact-driven ripple carry. Open circuit, not a continuously circulating counter.',kind:'assembly',laps:0},
 {id:'inc-register',title:'Increment register',desc:'0111 → 1000. Physical exit and all four rocker angles must agree.',kind:'assembly',laps:0},
 {id:'two-bit-counter',title:'Closed two-bit counter',desc:'One marble, four powered lifts, passive collector and the pinned return ribbon. Eight increments and seven returns; nominal custom prototype, not stock.',kind:'counter'},
 {id:'decjz',title:'DECJZ · conditional decrement',desc:'Not qualified. Requires shared read/write and two correct continuations.',kind:'blocked'},
 {id:'universal',title:'Universal construction',desc:'Ideal universality proof exists; stock mechanical realization and extensible memory are not qualified.',kind:'blocked'}
];
const expected=(id,a,b)=>({not:1-a,and:a&b,or:a|b,nand:1-(a&b),xor:a^b}[id]);
export async function createLesson(id,{a=0,b=0,cut=false,mode='physical',trialOffset=0}={}){
 const spec=lessons.find(l=>l.id===id);if(!spec||spec.kind==='blocked')throw new Error('No qualified physical circuit for this lesson');
 if(spec.kind==='counter'&&mode==='physical'){const {createCounterLesson}=await import('./counter-run.mjs');const run=await createCounterLesson(spec,{a,b,cut,trialOffset});run.mode=mode;return run;}
 if(mode==='semantic'&&cut)throw new Error('Floor removal is a physical intervention, not a semantic wire edit.');
 const exp=spec.kind==='counter'?makeCounterFixture(2*b+a):spec.kind==='route'?makeLogicExperiment({gate:id,a,b}):makeExperiment({component:id,bits:id==='two-bit-carry'?2:4,initialState:a?'right':'left'});
 if(spec.kind==='counter'){exp.instance=exp.circuit.instances[0];exp.entry={closed:true};exp.lapComponent='collector';}
 const semantic=mode==='semantic',backend=semantic?'semantic':'cpu';
 if(!semantic&&trialOffset!==0){const p=exp.circuit.port(exp.instance.id,'in'),side=[-p.normal[2],0,p.normal[0]];exp.marble.position=exp.marble.position.map((v,i)=>v+trialOffset*side[i]);}
 const session=spec.kind==='route'?await createLogicSession(exp,backend):await createSession(exp,backend);
 const logs=[], start=session.snapshot();let state=start, verdict='running',last=state.current.component,lastLap=0,lastCounter=0;
 const emit=(what,extra={})=>logs.push({t:state.current.time,what,...extra});
 emit(semantic?'Semantic entry':'Physical launch',{position:state.current.position,states:state.componentStates});
 let prevBits=JSON.stringify(state.componentStates),lastProgress=0;
 function check(s){
   state=s;const c=s.current,lap=c.laps??0;
   if(c.component!==last){emit(semantic?'Completed semantic traversal':'Port crossing / component change',{from:last,to:c.component,position:c.position,velocity:c.velocity});last=c.component;lastProgress=c.time;}
   let bits=JSON.stringify(s.componentStates);if(bits!==prevBits){emit(semantic?'Committed local state':'Observed hinge state',{states:s.componentStates});prevBits=bits;}
   if(lap>lastLap){if(id==='toggle-loop'&&s.componentStates.gate!==((a+lap)%2?'right':'left'))throw new Error('Wrong state at lap '+lap);emit(semantic?'Completed semantic cycle':'Completed physical lap',{lap,states:s.componentStates});lastLap=lap;lastProgress=c.time;}
   if(!c.position.every(Number.isFinite)||(!semantic&&Math.hypot(...c.velocity)>5))throw new Error('Invalid physical state');
   if(c.time-lastProgress>45)throw new Error('No port progress for 45 simulation seconds');
   if(spec.kind==='counter'&&lap>lastCounter){
     lastCounter=lap; const actual=registerValue(['bit-0','bit-1'],s.componentStates);
     if(actual!==BigInt((2*b+a+lap)%4))throw new Error('Wrong register state at collector');
     if(lap>=8)verdict='pass';
   }else if(spec.kind==='route'&&lap>=spec.laps){
     const outputs=s.logic.completed.at(-1)?.outputs;
     emit(semantic?'Semantic output rails':'Observed output rails',{outputs});
     if(id==='half-adder'){if(outputs?.xor?.value!==(a^b)||outputs?.and?.value!==(a&b))throw new Error('Wrong sum/carry rail');}
     else if(outputs?.[id]?.value!==expected(id,a,b))throw new Error('Wrong output rail');
     verdict='pass';
   }else if(spec.kind==='assembly'){
     if(spec.laps&&lap>=spec.laps){if(id==='toggle-loop'&&s.componentStates.gate!==(a?'left':'right'))throw new Error('Wrong final hinge state');verdict='pass';}
     else if(s.result){
       emit('Terminal observation',{result:s.result.status,component:s.result.component,output:s.result.output});
       if(s.result.status!=='exited')throw new Error('Marble '+s.result.status);
       if(id==='t-gate'&&(s.result.output!==(a?'right':'left')||s.componentStates.gate!==(a?'left':'right')))throw new Error('Wrong gate exit or final bit');
       if(exp.registerBits){const actual=registerValue(exp.registerBits,s.componentStates); emit(semantic?'Read retained state':'Read retained rocker angles',{value:actual.toString()});if(actual!==(id==='two-bit-carry'?2n:8n)||s.result.output!=='left')throw new Error('Wrong increment endpoint');}
       verdict='pass';
     }
   }
   if(verdict==='pass')emit(semantic?'PASS · ideal transition contract satisfied':'PASS · physical contract satisfied');
 }
 return {spec,exp,mode,scene:experimentScene(exp),logs,get state(){return state},get verdict(){return verdict},async step(){if(verdict!=='running')return state;try{check(await session.step());}catch(err){verdict='fail';emit('FAIL · '+err.message);}return state;},async dispose(){await session.dispose();}};
}
