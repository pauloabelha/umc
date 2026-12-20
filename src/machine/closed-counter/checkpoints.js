// Read-only observation of the physical B fixture. A crossing is an
// interpolated chord through the named aperture, not a sampled cell label.
const dot = (a,b) => a.reduce((sum,v,i)=>sum+v*b[i],0);
const diff = (a,b) => a.map((v,i)=>v-b[i]);
const bits = word => word.toString(2).padStart(2,'0');

function crossing(previous,current,port, {lateral=.018, minHeight=.004, maxHeight=.035}={}) {
  const from=diff(previous.position,port.position), to=diff(current.position,port.position);
  const d0=dot(from,port.normal), d1=dot(to,port.normal);
  if(!(d0<0&&d1>=0&&dot(current.velocity,port.normal)>0))return false;
  const fraction=-d0/(d1-d0);
  const offset=from.map((v,i)=>v+fraction*(to[i]-v));
  const side=[port.normal[2],0,-port.normal[0]];
  return Math.abs(dot(offset,side))<lateral&&offset[1]>minHeight&&offset[1]<maxHeight;
}

function gateWord(sample) {
  const state=sample.mechanisms;
  if(state?.length!==2||!state.some(m=>m.id==='bit-0/rocker')||!state.some(m=>m.id==='bit-1/rocker')) {
    throw new Error('Both physical hinges are required');
  }
  return state.reduce((v,m)=>v+(m.rotation[2]*Math.sign(m.rotation[3])>0?(m.id==='bit-0/rocker'?1:2):0),0);
}

export function counterCheckpoints({circuit,route,docks,marble}, initial=0) {
  const output=circuit.port('collector','out'), input=circuit.port('bit-0','in');
  const reader={...input,normal:input.normal.map(v=>-v)};
  const mouths=docks.map(id=>[id,circuit.port(id,'out')]);
  const waypoint = (name,normal)=>({id:'passive-return',port:{position:route.points[route.index[name]],normal},
    limits:{lateral:.030}});
  const lift = (id,output)=>({id,port:circuit.port(id,output)});
  const returnPath=[
    lift('lift','out'),lift('seam','out'),lift('lift2','out'),lift('seam2','out'),
    lift('lift3','out'),lift('seam3','out'),{...lift('lift4','out'),label:'Fourth crest',kind:'crest'},
    waypoint('south',[0,0,-1]),waypoint('east',[1,0,0]),waypoint('turn',[1,0,0]),waypoint('north',[0,0,1]),
    {id:'bit-0',port:reader,limits:{lateral:.015,maxHeight:.025},label:'Reader reentry',kind:'reentry'},
  ];
  const maxIncrements=8;
  let pathProgress=-1, lane=null, pending=null, completed=0, reentries=0, lastOutput=0, word=initial;
  const events=[];
  function event(kind,label,time) {
    events.push({kind,label,time,word:bits(word)});
    if(events.length>5)events.shift();
  }
  function observe(previous,current) {
    if(current.id!==marble.id)throw new Error('The physical marble identity changed');
    const time=current.time, observed=gateWord(current);
    const display=()=>{
      current.laps=completed;
      current.counter={completed,reentries,word:bits(word),events:[...events],
        waiting:pending?'Checking that the two bits hold':
          pathProgress<0?'Next: common collector':pathProgress<7?'Next: fourth crest':'Next: reader reentry'};
    };
    const failure=(status,output)=>{display();return {status,output};};
    if(current.position[1]<-.65)return failure('escaped','Marble left the supported route');
    if(time-lastOutput>42)return failure('timeout','No next collector crossing within 42 simulated seconds');
    if(pending) {
      if(observed!==pending.word)return failure('mismatch','The observed bit word did not settle');
      if(time-pending.time>=.25-1e-9) {
        completed++;
        word=observed;
        event('completed',`Increment ${completed} confirmed`,pending.time);
        pending=null;
        pathProgress=0;
      }
    }
    if(pathProgress>=0) {
      const step=returnPath[pathProgress];
      current.component=step.id;
      if(crossing(previous,current,step.port,step.limits)) {
        if(step.kind==='reentry'){
          if(observed!==word)return failure('mismatch','Retained word changed before reader reentry');
          reentries++;
        }
        if(step.label)event(step.kind,step.label,time);
        if(++pathProgress===returnPath.length){pathProgress=-1;lane=null;}
      }
    } else {
      const hits=mouths.filter(([,port])=>crossing(previous,current,port));
      if(hits.length) {
        if(hits.length!==1||lane)return failure('mismatch','More than one branch crossed');
        lane=hits[0][0];
      }
      current.component=lane?'collector':'bit-0';
      if(crossing(previous,current,output)) {
        const expected=(word+1)%4, expectedLane=['low','high-left','low','high-right'][word];
        if(!lane||lane!==expectedLane||pending||observed!==expected)
          return failure('mismatch','Observed branch or retained word differs from the counter');
        pending={word:observed,time};
        lastOutput=time;
      }
    }
    display();
    if(completed===maxIncrements)return {status:'exited',output:'Eight increments confirmed'};
    return null;
  }
  return observe;
}
