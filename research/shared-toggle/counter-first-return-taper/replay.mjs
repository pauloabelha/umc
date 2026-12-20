import {plate,first,second,third,thirdPlate,fourth,fourthPlate,fourthCheck} from '../counter-fourth-ferry/tier.mjs';
import {returnRoute} from './route.mjs';
import {readFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const base=resolve(process.argv[2]), get=path=>import(pathToFileURL(resolve(base,path)));
const baseline=JSON.parse(readFileSync(new URL('../counter-third-ferry/receipt.json',import.meta.url))).filter(x=>x.control==='intact');
const preflight=fourthCheck(baseline);
const old=JSON.parse(readFileSync(new URL('../counter-fourth-ferry/receipt.json',import.meta.url))).filter(x=>x.control==='intact');
if(!preflight.pass)throw Error('static gate');
const {incrementRegister}=await get('src/machine/increment-register.js');
// Read-only angular snapshot from the pinned physical backend. No
// Rapier option, collider, clock or force is changed.
const raw=readFileSync(resolve(base,'src/backends/physical.js'),'utf8');
const pin='velocity: [v.x*timeScale, v.y*timeScale, v.z*timeScale],mechanisms:';
if(raw.split(pin).length!==2) throw Error('unexpected physical backend');
const instrumented=raw.replace(pin,"velocity: [v.x*timeScale, v.y*timeScale, v.z*timeScale], angularVelocity:[body.angvel().x,body.angvel().y,body.angvel().z],mechanisms:")
  .replaceAll(/from '(\.\.\/[^']+)'/g,(_,p)=>"from '"+pathToFileURL(resolve(base,'src/backends',p))+"'")
  .replace("from '@dimforge/rapier3d-compat'","from '"+import.meta.resolve('@dimforge/rapier3d-compat')+"'");
const {physicalWorld}=await import('data:text/javascript;base64,'+Buffer.from(instrumented).toString('base64'));
const {physicalObserver}=await get('src/simulator/physical-observer.js');
const {Component}=await get('src/component.js');
const {Circuit}=await get('src/circuit.js');
const {ferry}=await get('src/components/ferry.js');
const {ramp}=await get('src/components/ramp.js');
const {straightTrack}=await get('src/components/straight-track.js');
const {curveTrack}=await get('src/components/curve-track.js');
const {CELL_SIZE:u}=await get('src/lattice.js');
const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
function sampleCrossing(a,b,port) {
  const p=sub(a.position,port.position), q=sub(b.position,port.position);
  const d0=dot(p,port.normal), d1=dot(q,port.normal);
  if(!(d0<0&&d1>=0))return null;
  const fraction=-d0/(d1-d0);
  const [x,y,z]=p.map((v,i)=>v+fraction*(q[i]-v));
  if(Math.abs(z)>=.018||y<=.004||y>=.035)return null;
  return {timeBracket:[a.time,b.time],offset:[x,y,z],velocity:b.velocity,angularVelocity:b.angularVelocity};
}

async function run(initial,hz,control='intact') {
  const {circuit:prefix}=incrementRegister({bits:2,value:BigInt(initial)});
  const cut=control==='approach-cut';
  const instances=[...prefix.instances], connections=[...prefix.connections], docks=[];
  const expected=initial%2===0?'low':initial===1?'high-left':'high-right';
  function lane(id,start,port,parts) {
    let from=start, output=port, position=prefix.port(start,port).position;
    for(const [n,[definition,yaw]] of parts.entries()){
      const piece=definition.instantiate(n===parts.length-1?id:id+'-'+n,{position,yaw});
      const [x,y,z]=definition.ports.out.position, c=Math.cos(yaw), q=Math.sin(yaw);
      position=position.map((v,i)=>v+[c*x+q*z,y,-q*x+c*z][i]);
      if(!(cut&&id===expected&&n===0)) instances.push(piece);
      if(!(cut&&id===expected&&n<=1)) connections.push({from:{component:from,port:output},to:{component:piece.id,port:'in'}});
      from=piece.id;output='out';
    }
    docks.push(id);
  }
  const line=length=>straightTrack({length:length*u,smoothEnds:true});
  lane('low','bit-0','left',[[ramp({length:3*u,drop:u}),Math.PI],[line(2),Math.PI]]);
  lane('high-left','bit-1','left',[[line(6),Math.PI],[line(2),Math.PI]]);
  const straight=line(11);
  const guide=new Component({...straight,physical(id) {
    const geometry=straight.physical(id);
    // Local negative z is the high-right track's outer wall.
    const x=8*u, length=3*u, outer=-.032, inner=-.023, rise=inner-outer;
    const angle=-Math.atan2(rise,length);
    geometry.bodies.push({id:id+'/recenter-guide',motion:'fixed',position:[x+length/2,.025,(outer+inner)/2],
      rotation:[0,Math.sin(angle/2),0,Math.cos(angle/2)],shape:{kind:'box',size:[Math.hypot(length,rise),.05,.004]},
      friction:.2,restitution:0,color:'#e7a82a'});
    return geometry;
  }});
  lane('high-right','bit-1','right',[[curveTrack({radius:u}),0],[curveTrack({radius:u}),-Math.PI/2],
    [guide,Math.PI]]);
  const assembly=new Circuit(instances,{connections});
  const span=16*u, funnel=12*u, x=-5*u, zLow=u, zHigh=7*u, zEnd=2*u;
  const ports=Object.fromEntries(docks.map(name=>{
    const p=assembly.port(name,'out');
    return [name,{direction:'input',position:p.position,normal:[1,0,0],up:[0,1,0]}];
  }));
  ports.out={direction:'output',position:[x-span,-u,1.5*u],normal:[-1,0,0],up:[0,1,0]};
  const collector=new Component({name:'PassiveCollector',elevation:'fall',ports,expectedDuration:1,
    evidence:{scope:'Provisional common collector for mechanically tested 2-bit branch outputs.'},
    semantic({input,marble}){if(!docks.includes(input))throw Error('bad input');return {output:'out',marble};},
    physical(id){
      const bodies=[];
      const box=(name,size,position,rotation=[0,0,0,1])=>bodies.push({id:id+'/'+name,
        shape:{kind:'box',size},position,rotation,motion:'fixed',friction:.2,restitution:0,color:'#e7a82a'});
      const gradient=Math.atan2(u,span);
      if(control!=='floor-cut')box('floor',[Math.hypot(span,u),.004,zHigh-zLow+.008],
        [x-span/2+.002*Math.sin(gradient),-u/2-.002*Math.cos(gradient),(zHigh+zLow)/2],
        [0,0,Math.sin(gradient/2),Math.cos(gradient/2)]);
      function wall(name,xa,za,xb,zb){
        const a=Math.atan2(za-zb,xb-xa);
        box(name,[Math.hypot(xb-xa,zb-za)+.0002,.128,.004],[(xa+xb)/2,-.004,(za+zb)/2],
          [0,Math.sin(a/2),0,Math.cos(a/2)]);
      }
      wall('low-wall',x,zLow-.002,x-funnel,zLow+.004);
      wall('low-outfeed',x-funnel,zLow+.004,x-span,zLow+.004);
      wall('funnel-wall',x,zHigh+.002,x-funnel,zEnd-.004);
      wall('outfeed-wall',x-funnel,zEnd-.004,x-span,zEnd-.004);
      return {bodies};
    }});
  instances.push(collector.instantiate('collector'));
  for(const name of docks)connections.push({from:{component:name,port:'out'},to:{component:'collector',port:name}});
  if(ports.out.position.some((v,i)=>Math.abs(v-first[i])>1e-10))throw Error('first pose mismatch');
  const wheel=ferry();
  const approach={direction:'input',position:[first[0]-.18,first[1]+.06,first[2]],normal:[1,0,0],up:[0,1,0]};
  const discharge={direction:'output',position:second,normal:[-1,0,0],up:[0,1,0]};
  const bridge=new Component({name:'PassiveBeveledSeam',ports:{in:approach,out:discharge},
    elevation:'fall',expectedDuration:1,evidence:{scope:'counter-beveled-tandem research'},
    semantic({marble}){return {marble,output:'out'};},
    physical(id){return {bodies:[{id:id+'/plate',...plate}]};}});
  instances.push(wheel.instantiate('lift',{position:first,yaw:Math.PI}),bridge.instantiate('seam'),
    wheel.instantiate('lift2',{position:second,yaw:Math.PI}));
  connections.push({from:{component:'collector',port:'out'},to:{component:'lift',port:'in'}},
    {from:{component:'lift',port:'out'},to:{component:'seam',port:'in'}},
    {from:{component:'seam',port:'out'},to:{component:'lift2',port:'in'}});
  const thirdSeam=new Component({name:'ThirdBeveledSeam',expectedDuration:1,elevation:'fall',
    ports:{in:{...approach,position:[second[0]-.18,second[1]+.06,second[2]]},
      out:{...discharge,position:third}},evidence:{scope:'Counter second passive support seam'},
    semantic({marble}){return {marble,output:'out'};},
    physical(id){return {bodies:[{id:id+'/plate',...thirdPlate}]};}});
  instances.push(thirdSeam.instantiate('seam2'),wheel.instantiate('lift3',{position:third,yaw:Math.PI}));
  connections.push({from:{component:'lift2',port:'out'},to:{component:'seam2',port:'in'}},
    {from:{component:'seam2',port:'out'},to:{component:'lift3',port:'in'}});
  const fourthSeam=new Component({name:'FourthBeveledSeam',expectedDuration:1,elevation:'fall',
    ports:{in:{...approach,position:[third[0]-.18,third[1]+.06,third[2]]},
      out:{...discharge,position:fourth}},evidence:{scope:'Counter fourth lift support seam'},
    semantic({marble}){return {marble,output:'out'};},
    physical(id){return {bodies:control==='fourth-cut'?[]:[{id:id+'/plate',...fourthPlate}]};}});
  instances.push(fourthSeam.instantiate('seam3'),wheel.instantiate('lift4',{position:fourth,yaw:Math.PI}));
  connections.push({from:{component:'lift3',port:'out'},to:{component:'seam3',port:'in'}},
    {from:{component:'seam3',port:'out'},to:{component:'lift4',port:'in'}});
  const original=new Circuit(instances,{connections});
  const start=original.port('lift4','out'), reader=original.port('bit-0','in');
  const route=returnRoute(start.position,reader.position,control==='return-cut');
  instances.push(route.component.instantiate('passive-return'));
  connections.push({from:{component:'lift4',port:'out'},to:{component:'passive-return',port:'in'}},
    {from:{component:'passive-return',port:'out'},to:{component:'bit-0',port:'in'}});
  const circuit=new Circuit(instances,{connections});
  if(process.env.PREFLIGHT==='1')return {points:route.points,index:route.index,prior:original.bodies(),return:circuit.bodies().at(-1)};
  const inlet=circuit.port('bit-0','in'), mouths=docks.map(name=>[name,circuit.port(name,'out')]);
  const id='counter-ball', radius=.011, position=inlet.position.map((x,i)=>x+inlet.up[i]*(radius+.002)-inlet.normal[i]*.005);
  const world=await physicalWorld(circuit,{timestep:1/hz});
  const read=s=>s.mechanisms.reduce((v,m)=>v+(m.rotation[2]*Math.sign(m.rotation[3])>0?(m.id==='bit-0/rocker'?1:2):0),0);
  const observe=physicalObserver(circuit,'bit-0',{radius});
  let crossings={},result=null,held=null,last=null,terminal=null,laneState=null,finishTick=null,crest=null,secondIn=null,secondCrest=null,thirdIn=null,thirdCrest=null,fourthIn=null,fourthCrest=null,maxY=-Infinity;
  let again=null, exitAgain=null, laneAgain=null, nextHold=null, tAgain=null, routeTrace=[], waypoints={}, missReader=null;
  function incoming(a,b){
    const port={position:reader.position,normal:[0,0,1]};
    const d0=a.position[2]-port.position[2], d1=b.position[2]-port.position[2];
    if(!(d0<0&&d1>=0))return null;
    const f=-d0/(d1-d0), offset=a.position.map((v,j)=>v+f*(b.position[j]-v)-port.position[j]);
    return Math.abs(offset[0])<.015&&offset[1]>.004&&offset[1]<.025&&b.velocity[2]>0 ?
      {timeBracket:[a.time,b.time],offset,velocity:b.velocity,state:read(b)}:null;
  }
  try {
    world.addMarble({id,radius,mass:.005,position});
    let before=world.snapshot(id);
    if(read(before)!==initial)throw Error('wrong initial state');
    const terminalPort=circuit.port('collector','out');
    const crestPort=circuit.port('lift','out');
    const tier2in=circuit.port('seam','out'),tier2out=circuit.port('lift2','out');
    const tier3in=circuit.port('seam2','out'),tier3out=circuit.port('lift3','out');
    const tier4in=circuit.port('seam3','out'),tier4out=circuit.port('lift4','out');
    for(let tick=1;tick<=48*hz;tick++){
      world.step();
      const now=world.snapshot(id);
      if(now.id!==id) throw Error('identity changed');
      for(const [name,mouth] of mouths) {
        const hit=sampleCrossing(before,now,mouth);
        if(hit&&!crossings[name]&&!fourthCrest) {crossings[name]=hit;laneState=read(now);}
      }
      const hit=sampleCrossing(before,now,terminalPort);
      if(hit&&!terminal){
        terminal={...hit,state:read(now)};

      }
      if(terminal&&now.time>terminal.timeBracket[1]){
        maxY=Math.max(maxY,now.position[1]);
        const upstairs=sampleCrossing(before,now,crestPort);
        if(upstairs&&!crest)crest={...upstairs,state:read(now)};
      }
      if(crest&&now.time>crest.timeBracket[1]){
        const entry2=sampleCrossing(before,now,tier2in);
        if(entry2&&!secondIn)secondIn={...entry2,state:read(now)};
        const exit2=sampleCrossing(before,now,tier2out);
        if(exit2&&!secondCrest)secondCrest={...exit2,state:read(now)};
      }
      if(secondCrest&&now.time>secondCrest.timeBracket[1]){
        const entry3=sampleCrossing(before,now,tier3in);
        if(entry3&&!thirdIn)thirdIn={...entry3,state:read(now)};
        const exit3=sampleCrossing(before,now,tier3out);
        if(exit3&&!thirdCrest)thirdCrest={...exit3,state:read(now)};
      }
      if(thirdCrest&&now.time>thirdCrest.timeBracket[1]){
        const entry4=sampleCrossing(before,now,tier4in);
        if(entry4&&!fourthIn)fourthIn={...entry4,state:read(now)};
        const exit4=sampleCrossing(before,now,tier4out);
        if(exit4&&!fourthCrest){fourthCrest={...exit4,state:read(now)};finishTick=tick;}
      }
      if(fourthCrest){
        if(tick%(hz/20)===0) routeTrace.push([now.time,...now.position,...now.velocity,read(now)]);
        const stages=[
          ['south',route.index.south,[0,0,-1]],
          ['east',route.index.east,[1,0,0]],
          ['eastern-end',route.index.turn,[1,0,0]],
          ['north',route.index.north,[0,0,1]],
        ];
        for(const [j,[name,i,normal]] of stages.entries()){
          if(waypoints[name]||j&&!waypoints[stages[j-1][0]])continue;
          const p=route.points[i], a=sub(before.position,p), b=sub(now.position,p);
          const d=dot(a,normal), e=dot(b,normal), side=[normal[2],0,-normal[0]];
          if(d<0&&e>=0){
            const f=-d/(e-d), o=a.map((x,k)=>x+f*(b[k]-x));
            if(Math.abs(dot(o,side))<.030&&o[1]>.004&&o[1]<.035)
              waypoints[name]={timeBracket:[before.time,now.time],offset:o,velocity:now.velocity};
          }
        }
        if(!again)again=incoming(before,now);
        if(!again&&!missReader&&before.position[2]<0&&now.position[2]>=0&&Math.abs(now.position[0]-reader.position[0])<.08)
          missReader={time:now.time,position:now.position,velocity:now.velocity};
        if(again&&!laneAgain)for(const [name,mouth] of mouths){
          const hit=sampleCrossing(before,now,mouth);
          if(hit)laneAgain={...hit,name,state:read(now)};
        }
        const end=again&&sampleCrossing(before,now,terminalPort);
        if(end&&laneAgain&&!exitAgain){exitAgain={...end,state:read(now)};tAgain=tick;}
        if(tAgain!==null&&tick===tAgain+hz/4)nextHold=read(now);
      }
      if(!result){
        const seen=observe(before,now);
        if(seen) result={status:seen.status,component:seen.component,output:seen.output,tick};
      }
      if(finishTick!==null&&tick===finishTick+hz/4)held=read(now);
      last=now;before=now;
      if(nextHold!==null||fourthCrest&&now.position[1]<-.65)break;
    }
    const seen=Object.keys(crossings), intended=seen.length===1&&seen[0]===expected;
    const next=(initial+1)%4;
    const entered=intended&&laneState===next&&terminal?.state===next&&terminal.velocity[0]<0&&
      terminal.timeBracket[0]>crossings[expected].timeBracket[1];
    const firstLift=entered&&crest?.state===next&&crest.timeBracket[0]>terminal.timeBracket[1]&&crest.velocity[0]<0;
    const same=baseline.find(r=>r.initial===initial&&r.hz===hz);
    const prefix=[['lane',same.crossings[expected],crossings[expected],.001],
      ['collector',same.terminal,terminal,.001],['crest1',same.crest,crest,.008],
      ['inlet2',same.secondIn,secondIn,.008],['crest2',same.secondCrest,secondCrest,.008],
      ['inlet3',same.thirdIn,thirdIn,.008],['crest3',same.thirdCrest,thirdCrest,.008]]
      .map(([name,b,a,tol])=>{
        if(!a)return {name,pass:false};
        const seconds=a.timeBracket[1]-b.timeBracket[1];
        const dy=a.offset[1]-b.offset[1],dz=a.offset[2]-b.offset[2];
        return {name,seconds,dy,dz,exact:JSON.stringify(a)===JSON.stringify(b),
          pass:Math.abs(seconds)<=tol+1e-9&&Math.abs(dy)<=.0005&&Math.abs(dz)<=.0005};
      });
    const secondLift=firstLift&&secondIn?.state===next&&secondCrest?.state===next&&
      secondIn.timeBracket[0]>crest.timeBracket[1]&&secondCrest.timeBracket[0]>secondIn.timeBracket[1]&&secondCrest.velocity[0]<0;
    const thirdLift=secondLift&&thirdIn?.state===next&&thirdCrest?.state===next&&
      thirdIn.timeBracket[0]>secondCrest.timeBracket[1]&&thirdCrest.timeBracket[0]>thirdIn.timeBracket[1]&&thirdCrest.velocity[0]<0;
    const pass=thirdLift&&prefix.every(p=>p.pass)&&(control==='fourth-cut'?fourthIn===null&&fourthCrest===null:
      fourthIn?.state===next&&fourthCrest?.state===next&&held===next&&fourthIn.timeBracket[0]>thirdCrest.timeBracket[1]&&
      fourthCrest.timeBracket[0]>fourthIn.timeBracket[1]&&fourthCrest.velocity[0]<0);
    const pinned=old.find(x=>x.initial===initial&&x.hz===hz);
    const strict=prefix.every(x=>x.pass)&&[['fourthIn',fourthIn],['fourthCrest',fourthCrest]].every(([key,x])=>
      x&&Math.abs(x.timeBracket[1]-pinned[key].timeBracket[1])<=.008
       &&[1,2].every(j=>Math.abs(x.offset[j]-pinned[key].offset[j])<=.0005));
    const secondWord=(next+1)%4, targetLane=next%2===0?'low':next===1?'high-left':'high-right';
    const routePass=!!(pass&&strict&&(control==='return-cut'?again===null&&exitAgain===null:
      Object.keys(waypoints).length===4&&again?.state===next&&laneAgain?.name===targetLane&&laneAgain?.state===secondWord&&
      exitAgain?.state===secondWord&&nextHold===secondWord));
    return {initial,hz,control,pass:routePass,prefixPass:pass&&strict,again,laneAgain,exitAgain,nextHold,waypoints,missReader,routeTrace,result,crossings,laneState,terminal,crest,secondIn,secondCrest,thirdIn,thirdCrest,
      fourthIn,fourthCrest,prefix,maxY,held,last:last?.position};

  }finally{world.dispose();}
}
const rows=[];
if(process.env.PREFLIGHT==='1')rows.push(await run(0,960));
else for(const hz of (process.env.TRIAL?[960]:[960,1920])){
  for(const initial of (process.env.TRIAL?[Number(process.env.TRIAL)-1]:[0,1,2,3])) rows.push(await run(initial,hz));
  if(!process.env.TRIAL)for(const initial of [0,1,2,3]) rows.push(await run(initial,hz,'return-cut'));
}
console.log(JSON.stringify(rows,null,2));
