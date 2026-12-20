import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';

const root=resolve(process.argv[2]);
const get=path=>import(pathToFileURL(resolve(root,path)).href);
const {incrementRegister}=await get('src/machine/increment-register.js');
const {physicalWorld}=await get('src/backends/physical.js');
const {physicalObserver}=await get('src/simulator/physical-observer.js');
const {Circuit}=await get('src/circuit.js');
const {multiply}=await get('src/geometry/transforms.js');

function cutCarry(circuit) {
  return new Circuit(circuit.instances.filter(i=>i.id!=='carry-0'),
    {cellSize:circuit.lattice.cellSize,connections:circuit.connections.filter(({from,to})=>
      from.component!=='carry-0'&&to.component!=='carry-0')});
}

async function run(initial,hz,cut=false) {
  const {circuit:full}=incrementRegister({bits:2,value:BigInt(initial)});
  const circuit=cut?cutCarry(full):full;
  const inlet=circuit.port('bit-0','in'), radius=.011, id='counter-ball';
  const position=inlet.position.map((x,i)=>x+inlet.up[i]*(radius+.002)-inlet.normal[i]*.005);
  const world=await physicalWorld(circuit,{timestep:1/hz});
  try {
    const read=snapshot=>{
      const frames=new Map(snapshot.mechanisms.map(m=>[m.id,m.rotation]));
      return [0,1].reduce((value,i)=>{
        const p=frames.get(`bit-${i}/rocker`);
        // Both bit gates have zero yaw. The sign of the hinge's Z twist
        // distinguishes the two declared rocker positions.
        const q=multiply([0,0,0,1],p);
        return value+(q[2]*Math.sign(q[3])>0?1<<i:0);
      },0);
    };
    world.addMarble({id,position,radius,mass:.005});
    const observe=physicalObserver(circuit,'bit-0',{radius});
    let prior=world.snapshot(id), result=null, after=null, leftBit0=false;
    if(read(prior)!==initial) throw Error('Fixture did not initialize at the pinned value');
    for(let tick=1;tick<=6*hz;tick++) {
      world.step(); const current=world.snapshot(id);
      if(current.id!==id) throw Error('Marble identity changed');
      const previousComponent=prior.component??'bit-0';
      const seen=observe(prior,current);
      if(previousComponent==='bit-0'&&current.component==='carry-0') leftBit0=true;
      if(seen) {
        result={status:seen.status,component:seen.component??null,output:seen.output??null,
          tick,state:read(current)};
        for(let i=0;i<hz/4;i++) world.step();
        after=read(world.snapshot(id));
        break;
      }
      prior=current;
    }
    after??=read(world.snapshot(id));
    const end=initial===0||initial===2?['bit-0','left']:
      initial===1?['bit-1','left']:['bit-1','right'];
    const pass=cut?((after>>1)===(initial>>1)&&result?.component!=='bit-1'):
      result?.status==='exited'&&result.component===end[0]&&result.output===end[1]&&after===((initial+1)%4);
    return {initial,hz,cut,leftBit0,result,heldState:after,pass};
  } finally {world.dispose();}
}
const rows=[];
for(const hz of [960,1920]) {
  for(const initial of [0,1,2,3]) rows.push(await run(initial,hz));
  for(const initial of [1,3]) rows.push(await run(initial,hz,true));
}
console.log(JSON.stringify(rows,null,2));
