import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
const base=resolve(process.argv[2]), get=path=>import(pathToFileURL(resolve(base,path)));
const {incrementRegister}=await get('src/machine/increment-register.js');
const {physicalWorld}=await get('src/backends/physical.js');
const {physicalObserver}=await get('src/simulator/physical-observer.js');
const {Circuit}=await get('src/circuit.js');
const {ramp}=await get('src/components/ramp.js');
const {straightTrack}=await get('src/components/straight-track.js');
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

async function run(initial,hz,cut=false) {
  const {circuit:prefix}=incrementRegister({bits:2,value:BigInt(initial)});
  const low=prefix.port('bit-0','left').position;
  const dock=straightTrack({length:2*u,smoothEnds:true}).instantiate('dock',
    {position:[low[0]-3*u,low[1]-u,low[2]],yaw:Math.PI});
  const bridge=ramp({length:3*u,drop:u}).instantiate('receiver',{position:low,yaw:Math.PI});
  const join=(a,b,port='out')=>({from:{component:a,port},to:{component:b,port:'in'}});
  const circuit=new Circuit([...prefix.instances,...(cut?[]:[bridge]),dock],{
    connections:[...prefix.connections,...(cut?[]:[join('bit-0','receiver','left'),join('receiver','dock')])]});
  const inlet=circuit.port('bit-0','in'), mouth=circuit.port('dock','out');
  const id='counter-ball', radius=.011, position=inlet.position.map((x,i)=>x+inlet.up[i]*(radius+.002)-inlet.normal[i]*.005);
  const world=await physicalWorld(circuit,{timestep:1/hz});
  const read=s=>s.mechanisms.reduce((v,m)=>v+(m.rotation[2]*Math.sign(m.rotation[3])>0?(m.id==='bit-0/rocker'?1:2):0),0);
  const observe=physicalObserver(circuit,'bit-0',{radius});
  let crossing=null,result=null,held=null,last=null;
  try {
    world.addMarble({id,radius,mass:.005,position});
    let before=world.snapshot(id);
    if(read(before)!==initial)throw Error('wrong initial state');
    for(let tick=1;tick<=6*hz;tick++){
      world.step();
      const now=world.snapshot(id);
      if(now.id!==id) throw Error('identity changed');
      crossing??=sampleCrossing(before,now,mouth);
      if(!result){
        const seen=observe(before,now);
        if(seen)result={status:seen.status,component:seen.component,output:seen.output,tick,state:read(now),position:now.position,velocity:now.velocity};
      }
      if(result&&tick===result.tick+hz/4)held=read(now);
      last=now;before=now;
      if(held!==null&&!cut)break;
    }
    const target=initial%2?['bit-1',initial===1?'left':'right']:['dock','out'];
    const pass=cut?crossing===null:result?.status==='exited'&&result.component===target[0]&&result.output===target[1]&&result.state===(initial+1)%4&&held===(initial+1)%4&&Boolean(crossing)===(initial%2===0);
    return {initial,hz,cut,pass,result,crossing,held,last:last?.position};
  }finally{world.dispose();}
}
const rows=[];
for(const hz of [960,1920]){
  for(const initial of [0,1,2,3]) rows.push(await run(initial,hz));
  for(const initial of [0,2]) rows.push(await run(initial,hz,true));
}
console.log(JSON.stringify(rows,null,2));
