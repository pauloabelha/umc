import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const base=resolve(process.argv[2]), get=path=>import(pathToFileURL(resolve(base,path)));
const {incrementRegister}=await get('src/machine/increment-register.js');
const {physicalWorld}=await get('src/backends/physical.js');
const {physicalObserver}=await get('src/simulator/physical-observer.js');
const {Component}=await get('src/component.js');
const {Circuit}=await get('src/circuit.js');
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
  return {timeBracket:[a.time,b.time],offset:[x,y,z],velocity:b.velocity};
}

async function run(initial,hz,cut=false,guided=true) {
  const {circuit:prefix}=incrementRegister({bits:2,value:BigInt(initial)});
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
    [guided?guide:straight,Math.PI]]);
  const circuit=new Circuit(instances,{connections});
  const inlet=circuit.port('bit-0','in'), mouths=docks.map(name=>[name,circuit.port(name,'out')]);
  const id='counter-ball', radius=.011, position=inlet.position.map((x,i)=>x+inlet.up[i]*(radius+.002)-inlet.normal[i]*.005);
  const world=await physicalWorld(circuit,{timestep:1/hz});
  const read=s=>s.mechanisms.reduce((v,m)=>v+(m.rotation[2]*Math.sign(m.rotation[3])>0?(m.id==='bit-0/rocker'?1:2):0),0);
  const observe=physicalObserver(circuit,'bit-0',{radius});
  let crossings={},result=null,held=null,last=null;
  try {
    world.addMarble({id,radius,mass:.005,position});
    let before=world.snapshot(id);
    if(read(before)!==initial)throw Error('wrong initial state');
    for(let tick=1;tick<=6*hz;tick++){
      world.step();
      const now=world.snapshot(id);
      if(now.id!==id) throw Error('identity changed');
      for(const [name,mouth] of mouths) {const hit=sampleCrossing(before,now,mouth); if(hit)crossings[name]??=hit;}
      if(!result){
        const seen=observe(before,now);
        if(seen)result={status:seen.status,component:seen.component,output:seen.output,tick,state:read(now),position:now.position,velocity:now.velocity};
      }
      if(result&&tick===result.tick+hz/4)held=read(now);
      last=now;before=now;
      if(held!==null&&!cut)break;
    }
    const seen=Object.keys(crossings);
    const pass=cut?seen.length===0:result?.status==='exited'&&result.component===expected&&result.output==='out'&&result.state===(initial+1)%4&&held===(initial+1)%4&&seen.length===1&&seen[0]===expected;
    return {initial,hz,cut,guided,pass,result,crossings,held,last:last?.position};

  }finally{world.dispose();}
}
const rows=[];
for(const hz of [960,1920]){
  for(const initial of [0,1,2,3]) rows.push(await run(initial,hz));
  for(const initial of [0,1,2,3]) rows.push(await run(initial,hz,true));
  for(const initial of [0,1,2,3]) rows.push(await run(initial,hz,false,false));
}
console.log(JSON.stringify(rows,null,2));
