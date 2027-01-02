// The same generic viewer for any placed unbranched one-in/one-out Component.
// No part names or per-mechanism execution rules in this adapter.
import {physicalPlan,assemble} from '../../../../../src/installation.js';
import {pathFixture} from '../../../../../src/fixture.js';
import {describeParts} from '../m08/assembly.mjs';

export function fixtureModel(node,mode){
  if(!['semantic','physics'].includes(mode))throw Error('Unknown fixture execution layer');
  const physical=mode==='physics', meta=node.describe();
  const plan=physicalPlan(node),circuit=assemble(plan,{});
  if(meta.inputs.length!==1||meta.outputs.length!==1)throw Error('Expected a named single path');
  const [inlet]=meta.inputs,[outlet]=meta.outputs;
  const byId=new Map(plan.parts.map(part=>[part.id,part]));
  const path=[];let socket=plan.inputs[inlet];
  while(socket){
    if(path.some(p=>p.id===socket.component))throw Error('Fixture must be open');
    const part=byId.get(socket.component);
    path.push(part);
    const [port]=part.component.outputs;
    socket=circuit.next(part.id,port);
  }
  if(path.length!==plan.parts.length||plan.outputs[outlet].component!==path.at(-1)?.id)throw Error('Fixture must cover the Component boundary');
  const {marble,end}=pathFixture(circuit,path);
  const exp={...describeParts(circuit),entry:marble.position,radius:marble.radius};
  const dt=1/(60*Math.max(4,...path.map(p=>p.component.subdivisions)));
  return {
    clock:physical?{frequency:1/dt,step:1,limit:Math.ceil(.5/dt)}:{frequency:4,step:1,limit:4},
    controls(){return {fields:[],speed:{values:[.25,1,2,4,8,16],value:physical?4:1}}},
    actions(){return {}},
    async open(){
      const rig=physical?await node.physics({timestep:dt}):null;
      const admissions=rig&&node.admissions(rig), semantic=rig?null:node.semantic();
      const events=[];let result=null,running=false,drops=0,tick=0,contacts=[],logicalPosition=null;
      const material=meta.inputTypes[inlet][0];
      function start(){
        if(running||result?.status==='fail')return;
        result=null;running=true;drops++;contacts=[];logicalPosition=marble.position;
        if(rig)admissions.send(inlet,material);
      }
      function snapshot(){
        const observation=rig?.snapshot(),time=observation?.time??tick;
        const position=rig?observation.marbles[0]?.position:(result?end:running?logicalPosition:null);
        const mechanisms=rig?[...observation.mechanisms,...rig.driveSnapshot()]:[];
        return {status:result?.status==='fail'?'failed':running?'running':'ready',result,drops,current:{position,time,mechanisms}};
      }
      function step(count){
        while(running&&count-->0){
          if(rig){
            rig.step();
            if(rig.status==='running')continue;
            result=rig.history.at(-1);
            if(!result)throw Error('Missing observed exit');
          }else{
            tick++;
            const response=semantic.step(contacts.length?{}:{[inlet]:[{id:'M'+drops,material}]});
            if(response.events.length!==1)throw Error('Expected one transport contact');
            const [{id,output}]=response.events;
            contacts.push(id+'.'+output);
            const {position,up}=circuit.port(id,output);
            logicalPosition=position.map((v,i)=>v+marble.radius*up[i]);
            if(!response.ready)continue;
            const emitted=response.outputs[outlet];
            if(emitted?.length!==1||emitted[0].material!==material||emitted[0].id!=='M'+drops)throw Error('Unexpected semantic transition');
            result={status:'pass',exit:outlet,time:tick,material,contacts:[...contacts]};
          }
          running=false;events.push(result);
        }
        return snapshot();
      }
      return {exp,scene:{},caption:physical?'Independent collision simulation · nominal sphere':'One logical contact per step · no physics',
        get events(){return events},start,snapshot,step,dispose:()=>rig?.dispose(),
        read(s){return {current:s.current,data:{drops:String(s.drops),exit:s.result?.exit??'',time:String(s.current.time),contacts:contacts.join(',')},text:s.result?('Run '+s.drops+' · '+(s.result.exit??s.result.reason??'failed')):running?'In flight':'Ready'}},
        history(rows){return {words:[],lines:rows.map((r,i)=>(i+1)+' · '+r.status+' · '+(r.exit??r.reason??'')+' · '+r.time.toFixed(3)+(r.contacts?' · '+r.contacts.join(' → '):''))}}
      };
    }
  };
}
