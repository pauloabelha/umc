// Passive observation: all decisions/actions inside the world are unchanged from B.
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
const dot=(a,b)=>a.reduce((sum,x,i)=>sum+x*b[i],0);
const span=(before,after,p,n)=>{
  const a=sub(before.position,p), b=sub(after.position,p);
  const u=dot(a,n),v=dot(b,n);
  if(!(u<0&&v>=0))return null;
  const t=-u/(v-u);
  return a.map((x,j)=>x+t*(b[j]-x));
};
export async function observeSustained({circuit,physicalWorld,route,initial,hz,control,docks,sampleCrossing}){
  const input=circuit.port('bit-0','in');
  const inlet=[0,0,1], id='counter-ball', radius=.011;
  const position=input.position.map((x,i)=>x+input.up[i]*(radius+.002)-input.normal[i]*.005);
  const initialVelocity=[0,0,0], world=await physicalWorld(circuit,{timestep:1/hz});
  const hips = s=>s.mechanisms.map(m=>({id:m.id,q:m.rotation}));
  const word = s=>hips(s).reduce((p,m)=>p+(m.q[2]*Math.sign(m.q[3])>0?(m.id==='bit-0/rocker'?1:2):0),0);
  const lanes=docks.map(name=>[name,circuit.port(name,'out')]);
  const common=circuit.port('collector','out');
  const lifts=[['crest1','lift','out'],['inlet2','seam','out'],['crest2','lift2','out'],
    ['inlet3','seam2','out'],['crest3','lift3','out'],['inlet4','seam3','out'],['crest4','lift4','out']]
    .map(([name,c,p])=>[name,circuit.port(c,p)]);
  const ways=[['south','south',[0,0,-1]],['east','east',[1,0,0]],
    ['eastern-end','turn',[1,0,0]],['north','north',[0,0,1]]]
    .map(([name,index,n])=>[name,route.points[route.index[index]],n]);
  const phase=[...lifts.map(([name])=>name),...ways.map(([name])=>name)];
  let completions=[], returns=[], laneSeen=null, phases=[], loose=[], hingeEdges=[], fail=null,last,
    tickAtCheckpoint=0, hold=null, lastWord=initial, seenEast=false, tail=[];
  const stage = ()=>completions.length===returns.length?'initial collector': 
    pendingReturn()?(phase[phases.length]??'reader'): 'lane/common collector';
  function pendingReturn(){return completions.length===returns.length+1;}
  const traced=(prior,now,offset,name)=>({name,timeBracket:[prior.time,now.time],offset,
    velocity:now.velocity,angles:hips(now),word:word(now)});
  try{
    world.addMarble({id,radius,mass:.005,position,velocity:initialVelocity});
    let before=world.snapshot(id);
    if(word(before)!==initial)throw Error('wrong physical initialization');
    for(let tick=1;tick<=336*hz;tick++){
      world.step();
      const now=world.snapshot(id); last=now;
      if(now.id!==id)throw Error('identity changed');
      const state=word(now), dt=now.time;
      if(state!==lastWord){hingeEdges.push({t:dt,word:state,angles:hips(now)});lastWord=state;}
      if(tick%(hz/10)===0){
        tail.push([dt,...now.position,...now.velocity,state]);
        if(tail.length>250)tail.shift();
      }
      if(hold&&tick===hold.tick+hz/4){
        hold.observedAfter250ms=state;
        if(state!==hold.word){fail={why:'hold',time:dt,stage:'collector hold',state};break;}
        hold=null;
        if(completions.length===8)break;
      }
      const reader=span(before,now,input.position,inlet);
      if(reader&&Math.abs(reader[0])<.08&&reader[1]>.004&&reader[1]<.035){
        const hit=traced(before,now,reader,'reader');
        if(Math.abs(reader[0])>=.015||reader[1]>=.025||now.velocity[2]<=0){
          loose.push(hit); fail={why:'reader envelope',time:dt,stage:'reader',hit};break;
        }
        if(!pendingReturn()||phases.length!==phase.length||state!==completions.at(-1)?.word){
          fail={why:'unexpected reader',time:dt,stage:stage(),hit};break;
        }
        returns.push({...hit,through:phases}); phases=[]; laneSeen=null;
      }
      for(const [name,mouth] of lanes){
        const event=sampleCrossing(before,now,mouth);
        if(!event)continue;
        if(laneSeen||pendingReturn()){fail={why:'unexpected lane',time:dt,stage:stage(),name,event};break;}
        laneSeen={...event,name,word:state,angles:hips(now)};
      }
      if(fail)break;
      const exit=sampleCrossing(before,now,common);
      if(exit){
        const ordinal=completions.length+1, prior=(initial+ordinal-1)%4, expected=(prior+1)%4;
        const name=prior%2===0?'low':prior===1?'high-left':'high-right';
        if(!laneSeen||pendingReturn()||hold||laneSeen.name!==name||laneSeen.word!==expected||state!==expected){
          fail={why:'incorrect completion',time:dt,stage:stage(),event:exit,laneSeen,word:state,expected};break;
        }
        hold={...exit,tick,word:state,angles:hips(now),lane:laneSeen,ordinal};
        completions.push(hold); tickAtCheckpoint=tick; laneSeen=null;
      }
      if(pendingReturn()){
        const next=phase[phases.length];
        const lift=lifts.find(([name])=>name===next);
        const way=ways.find(([name])=>name===next);
        if(lift){
          const e=sampleCrossing(before,now,lift[1]);
          if(e)phases.push({...e,name:next,word:state,angles:hips(now)});
        } else if(way){
          const [,point,normal]=way, o=span(before,now,point,normal), side=[normal[2],0,-normal[0]];
          if(o&&Math.abs(dot(o,side))<.03&&o[1]>.004&&o[1]<.035){
            phases.push(traced(before,now,o,next)); if(next==='east')seenEast=true;
          }
        }
      }
      if(now.position[1]<-.65){fail={why:'fall',time:dt,stage:stage(),last:now.position};break;}
      if(tick-tickAtCheckpoint>=42*hz){fail={why:'checkpoint timeout',time:dt,stage:stage(),last:now.position};break;}
      before=now;
    }
    if(!fail&&completions.length<8)fail={why:'global cap',time:last?.time,stage:stage()};
    const pass=control==='return-cut' ?
      completions.length===1&&returns.length===0&&seenEast&&fail?.why==='fall'&&completions[0].observedAfter250ms===completions[0].word :
      completions.length===8&&returns.length===7&&!fail&&completions.every(c=>c.observedAfter250ms===c.word);
    return {initial,hz,control,pass,ballId:id,completions,returns,uncompletedReturn:phases,loose,fail,hingeEdges,tail,last};
  }finally{world.dispose();}
}
