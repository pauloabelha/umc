import {straightTrack} from '../../../src/components/straight-track.js';
import {Circuit} from '../../../src/circuit.js';
import {fixture, crossing, opposite} from '../transverse/model.mjs';

const track = straightTrack();
const ends = [
  ['left', 'upper', [0,-.060,.120]],
  ['right','upper', [.18,-.060,.120]],
  ['right','lower', [.18,-.120,.060]],
].map(([side,lane,position]) => {
  const id = side + '-' + lane;
  const sign = side === 'left' ? -1 : 1;
  const instance = track.instantiate(id,{position, yaw: sign < 0 ? Math.PI : 0});
  const port = new Circuit([instance]).port(id,'out');
  return {side,lane,sign,instance,port};
});

export async function trial({hz,bit,word,cut=false,dx=0,dz=0,x=115,z=81.5,y=80}, feed=null) {
  const pieces = ends.filter(e => !cut || e.lane === 'upper').map(e => e.instance);
  if (feed) pieces.push(feed.instance);
  const f = await fixture(bit,hz,new Circuit(pieces).bodies());
  const calls = [];
  let expected = bit;
  try {
    for (const input of word) {
      const exits = [];
      const rolling = feed && input === 'R';
      const position = rolling ? feed.position : input === 'S' ? [(90+dx)/1000,.073,(5+dz)/1000] :
        [(x+dx)/1000,y/1000,(z+dz)/1000];
      const run = f.measure(position,(a,b)=>{
        if (rolling) feed.observe(a,b);
        for (const {side,lane,sign,port} of ends) {
          const [px,py,pz] = port.position;
          const point = crossing(a,b,0,px,sign);
          if (!point) continue;
          const height = point.mm[1]-py*1000;
          const offset = point.mm[2]-pz*1000;
          if (height>4 && height<25 && Math.abs(offset)<19.5)
            exits.push({side,lane,point,height,offset,speed:sign*point.velocity[0]});
        }
      },rolling ? feed.velocity : [0,0,0],3);
      const want = input === 'S' ? expected : 'right';
      const dir = want === 'left' ? -1 : 1;
      const lane = input === 'S' ? 'upper' : 'lower';
      const [e] = exits;
      const delivered = exits.length===1 && e.side===want && e.lane===lane && e.speed>0;
      const ok = (expected==='left'?-1:1)*run.initial>=.35 && !!run.exit &&
        run.exit.time - run.start <= 2 && run.exit.side === want &&
        run.exit.mm[1] > 0 && run.exit.mm[1] < 50 && dir * run.exit.velocity[0] > 0 &&
        run.flips === (expected===want?1:0) && dir * run.atExit < 0 &&
        dir * run.final <= -.35 && (cut && lane==='lower' ? exits.length===0 : delivered);
      calls.push({input,expected,run,exits,ok});
      expected = opposite(want);
    }
  } finally { f.dispose(); }
  return {hz,bit,word,cut,dx,dz,x,z,y,calls};
}
