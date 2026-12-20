import {straightTrack} from '../../../src/components/straight-track.js';
import {Circuit} from '../../../src/circuit.js';
import {fixture, crossing, opposite} from './model.mjs';

const track = straightTrack();
const ends = [];
for (const side of ['left','right']) {
  const sign = side === 'left' ? -1 : 1;
  for (const lane of ['upper','lower']) {
    const id = side+'-'+lane;
    const position = [.09 + sign*.09, lane === 'upper' ? -.06 : -.12, lane === 'upper' ? .12 : .06];
    const instance = track.instantiate(id,{position, yaw:sign < 0 ? Math.PI : 0});
    const port = new Circuit([instance]).port(id,'out');
    ends.push({side,lane,sign,instance,port});
  }
}

export async function trial(hz,bit,word,cut,dx,dz,near=.0785) {
  const pieces = ends.filter(e => !cut || e.lane === 'upper').map(e => e.instance);
  const f = await fixture(bit,hz,new Circuit(pieces).bodies());
  const calls = [];
  try {
    for (const input of word) {
      const exits = [];
      const position = [.09+dx/1000, input === 'S' ? .073 : .08,
        (input === 'S' ? .005 : near)+dz/1000];
      const run = f.measure(position,(a,b)=>{
        for (const {side,lane,sign,port} of ends) {
          const [x,y,z] = port.position;
          const point = crossing(a,b,0,x,sign);
          if (!point) continue;
          const height = point.mm[1]-y*1000;
          const offset = point.mm[2]-z*1000;
          if (height>4 && height<25 && Math.abs(offset)<19.5)
            exits.push({side,lane,point,height,offset,speed:sign*point.velocity[0]});
        }
      },[0,0,0],3);
      calls.push({input,run,exits});
    }
  } finally { f.dispose(); }
  let side = bit;
  for (const c of calls) {
    const lane = c.input === 'S' ? 'upper' : 'lower';
    const [e] = c.exits;
    const delivered = c.exits.length===1 && e.side===side && e.lane===lane && e.speed>0;
    c.ok = c.run.pass && c.run.exit.side===side &&
      (cut && lane==='lower' ? c.exits.length===0 : delivered);
    side = opposite(side);
  }
  return {hz,bit,word,cut,dx,dz,calls};
}

if (process.argv[1]?.endsWith('/tracks.mjs')) {
  const hz = Number(process.argv[2]);
  const bit = process.argv[3];
  for (const word of ['ST','TS','SS','TT']) {
    console.log(JSON.stringify(await trial(hz,bit,word,false,0,0)));
  }
  for (const word of ['ST','TS']) {
    console.log(JSON.stringify(await trial(hz,bit,word,true,0,0)));
    for (const dx of [-1,0,1]) for (const dz of [-1,0,1]) {
      if (dx || dz) console.log(JSON.stringify(await trial(hz,bit,word,false,dx,dz)));
    }
  }
}
