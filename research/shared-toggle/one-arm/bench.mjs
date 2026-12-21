// The fixture moves the marble between stations. Only the receiver name
// and the exported netlist select a destination. No bit oracle is used.
import fs from 'node:fs';
import {makeExperiment} from '../../../src/simulator/catalog.js';
import {physicalWorld} from '../../../src/backends/physical.js';
import {straightTrack} from '../../../src/components/straight-track.js';
import {Circuit} from '../../../src/circuit.js';
import {crossing} from '../transverse/model.mjs';

const wires = Object.fromEntries(fs.readFileSync(new URL('wires.txt',import.meta.url),'utf8')
  .trim().split('\n').map(line => line.split(' ')));
const gates = ['X','Y','Z'];
const track = straightTrack();
const z = {X:0,Y:.6,Z:1.2};

function station(v, bit, cut) {
  const gate = makeExperiment({component:'t-gate',scale:1,initialState:bit ? 'right':'left'});
  const tracks = new Circuit([
    track.instantiate('common',{position:[0,-.06,.09],yaw:Math.PI}),
    track.instantiate('short',{position:[.24,-.36,.09]}),
    track.instantiate('long',{position:[.36,-.30,.09]}),
  ]);
  const bodyList = [...gate.circuit.bodies(),...tracks.bodies()];
  const bodies = bodyList.filter(b => !(cut && v==='Z' && b.id.startsWith('long/')))
    .map(b => ({...b,id:v+'/'+b.id,position:[b.position[0],b.position[1],b.position[2]+z[v]]}));
  const ends = ['common','short','long'].map(name=>({
    name, sign:name==='common'?-1:1, point:tracks.port(name,'out').position,
  }));
  return {bodies,ends,marble:gate.marble};
}

function angles(s) {
  return gates.map(v=>{
    const [,,a,b] = s.mechanisms.find(m=>m.id===v+'/gate/rocker').rotation;
    return 2*Math.atan2(a,b);
  });
}

async function trial(hz,bit,word,cut) {
  const sites = gates.map(v=>station(v,v==='X'?bit:0,cut));
  const world = await physicalWorld({physicalSupported:true,scale:1,
    bodies:()=>sites.flatMap(s=>s.bodies)}, {timestep:1/hz});
  const marble = sites[0].marble;
  let first = true;
  function drop(inlet) {
    const [v,f] = inlet;
    const position = f==='A'?[.09,.073,.005+z[v]]:[.09,.26,.09+z[v]];
    if (first) world.addMarble({...marble,position,velocity:[0,0,0]});
    else world.releaseMarble(marble.id,position);
    first = false;
    let a = world.snapshot(marble.id);
    const start = a.time, before=angles(a), flips=[0,0,0];
    const sign=before.map(Math.sign), arms=[], outs=[];
    const ends=sites[gates.indexOf(v)].ends;
    for (let i=0;i<2*hz;i++) {
      world.step();
      const b = world.snapshot(marble.id);
      angles(b).forEach((value,j)=>{
        const dir = Math.sign(value)||sign[j];
        if (dir!==sign[j]) flips[j]++;
        sign[j]=dir;
      });
      for (const dir of [-1,1]) {
        const p = crossing(a,b,0,dir<0?0:.18,dir);
        if(p && p.mm[1]>0 && p.mm[1]<50 && dir*p.velocity[0]>0)
          arms.push({dir,t:p.time-start});
      }
      for (const {name,sign:dir,point:[x,y,cz]} of ends) {
        const p=crossing(a,b,0,x,dir);
        if(!p) continue;
        const height=p.mm[1]-1000*y, lateral=p.mm[2]-1000*(cz+z[v]);
        if(height>4 && height<25 && Math.abs(lateral)<19.5 && dir*p.velocity[0]>0)
          outs.push({name,t:p.time-start,height,lateral,speed:dir*p.velocity[0]});
      }
      a=b;
    }
    return {inlet,before,after:angles(a),flips,arms,outs};
  }

  const calls=[];
  try {
    for (const label of word) {
      const hits=[];
      let p=wires[label];
      while (p?.length===2 && hits.length<5) {
        const h=drop(p);
        hits.push(h);
        p=h.outs.length===1?wires[p[0]+'.'+h.outs[0].name]:null;
      }
      calls.push({label,hits,exit:p});
      if (p?.length!==1) break;
    }
    return {hz,bit,word,cut,calls};
  } finally {world.dispose();}
}

const hz=Number(process.argv[2]), bit=Number(process.argv[3]);
if (![960,1920].includes(hz)||![0,1].includes(bit)) throw new Error('Expected 960|1920 and 0|1');
for(let i=0;i<16;i++) {
  const word=i.toString(2).padStart(4,'0').replaceAll('0','S').replaceAll('1','T');
  console.log(JSON.stringify(await trial(hz,bit,word,false)));
}
if(!bit) console.log(JSON.stringify(await trial(hz,0,'S',true)));
