import {pathToFileURL} from 'node:url';
import {fixture, crossing, opposite} from '../transverse/model.mjs';
import {Circuit} from '../../../src/circuit.js';
import {straightTrack} from '../../../src/components/straight-track.js';

const track = straightTrack();
const names = ['common', 'short', 'long'];
const receivers = (short, long) => new Circuit([
  track.instantiate('common', {position:[0,-.06,.09], yaw:Math.PI}),
  track.instantiate('short', {position:[short[0],short[1],.09]}),
  track.instantiate('long', {position:[long[0],long[1],.09]}),
]);
const rig = receivers([.30,-.36],[.36,-.30]);
const pilot = receivers([.24,-.30],[.36,-.24]);
const spaced = receivers([.24,-.36],[.36,-.30]);

// Each fixture retains its own rocker. No expected outcome enters drop().
export async function jump(initial, hz, mode = 'shift') {
  if (!['pilot','intact','cut','ramp','shift'].includes(mode))
    throw new Error('Unknown receiver geometry');
  const ramp = mode === 'ramp' || mode === 'shift';
  const setup = mode === 'pilot' ? pilot : mode === 'shift' ? spaced : rig;
  const interval = mode === 'shift' ? 2 : 1.5;
  const ends = names.map(name => ({
    name, sign:name==='common' ? -1 : 1, port:setup.port(name,'out').position,
  }));
  const bodies = setup.bodies().filter(b => mode!=='cut' || !b.id.startsWith('long/'));
  const f = await fixture(initial,hz,bodies);
  return {
    dispose: () => f.dispose(),
    drop(input, offset = [0,0,0]) {
      if (input !== 'A' && input !== 'B') throw new Error('Use A or B');
      const [dx,dy,dz] = offset;
      const outputs = [];
      let range = null;
      const onRamp = input==='A' && ramp;
      const y = input==='B' ? .26 : onRamp ? .073 : .065;
      const position = [.09+dx/1000, y+dy/1000, (onRamp ? .005 : .09)+dz/1000];
      const gate = f.measure(position, (a,b) => {
        range ??= crossing(a,b,1,ends[2].port[1]+.011,-1)?.mm[0];
        for (const {name,sign,port:[x,y,z]} of ends) {
          const p = crossing(a,b,0,x,sign);
          if (!p) continue;
          const height = p.mm[1]-1000*y, lateral = p.mm[2]-1000*z;
          const speed = sign*p.velocity[0];
          if (height>4 && height<25 && Math.abs(lateral)<19.5 && speed>0)
            outputs.push({name,height,lateral,speed,time:p.time});
        }
      },[0,0,0],interval);
      return {gate, outputs, range:range ?? null};
    },
  };
}

async function run(hz, initial, offset, word, mode) {
  const f = await jump(initial,hz,mode);
  let expected = initial;
  try {
    for (const [index,input] of [...word].entries()) {
      const {gate,outputs,range} = f.drop(input,offset);
      const want = expected==='left' ? 'common' : input==='A'||mode==='cut' ? 'short' : 'long';
      const ok = gate.pass && (expected==='left' ? -gate.initial : gate.initial)>=.35 &&
        gate.exit.side===expected && outputs.length===1 && outputs[0].name===want &&
        outputs[0].time>gate.exit.time && gate.end-outputs[0].time>=.25;
      console.log(JSON.stringify({mode,hz,initial,offset,word,index,input,expected,want,
        gate,range:expected==='right' ? range : null,outputs,ok}));
      expected = opposite(expected);
    }
  } finally {
    f.dispose();
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const hz = Number(process.argv[2]), start = process.argv[3];
  if (![960,1920].includes(hz) || !['left','right'].includes(start))
    throw new Error('Use node run.mjs <960|1920> <left|right>');
  const grid = [-1,0,1];
  for (const dx of grid) await run(hz,start,[dx,0,0],'ABBA','pilot');
  for (const word of ['ABBA','BAAB']) {
    await run(hz,start,[0,0,0],word,'cut');
    for (const dx of grid) for (const dy of grid) for (const dz of grid)
      await run(hz,start,[dx,dy,dz],word,'intact');
  }
  for (const mode of ['ramp','shift'])
    for (const dx of grid) await run(hz,start,[dx,0,0],'ABBA',mode);
}
