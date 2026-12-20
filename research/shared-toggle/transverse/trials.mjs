import {crossing, fixture, opposite} from './model.mjs';
import {receiver, shelfPlane, trayPlane, trayHeight} from './receiver.mjs';

function observe(exits, a, b) {
  for (const sign of [-1,1]) {
    const point = crossing(a,b,0,.09 + sign*shelfPlane,sign);
    if (!point) continue;
    const [,y,z] = point.mm;
    if (Math.abs(z-105) < 6 && y > -10 && y < 12) {
      exits.push({...point, port: sign < 0 ? 'left' : 'right', speed:sign*point.velocity[0]});
    }
  }
  const point = crossing(a,b,2,trayPlane,-1);
  if (!point) return;
  const [x,y] = point.mm;
  if (Math.abs(x-90) < 14 && y > trayHeight*1000+3 && y < trayHeight*1000+25) {
    exits.push({...point, port:'through', speed:-point.velocity[2]});
  }
}

export async function experiment({hz,bit,word,control,drop=[.09,.08,.0785],ramp=null}, build = receiver) {
  const f = await fixture(bit,hz,build(control));
  const calls = [];
  try {
    for (const input of word) {
      const exits = [];
      const run = f.measure(input === 'S' ? ramp : drop,(a,b)=>observe(exits,a,b),[0,0,0],3);
      calls.push({input,run,exits});
    }
  } finally { f.dispose(); }
  // All scoring is downstream of the last physical step.
  let old = bit;
  for (const call of calls) {
    const {input,run,exits} = call;
    const target = input === 'S' ? old : 'through';
    const cut = (input === 'T' && control === 'no-floor') || (input === 'S' && control === 'no-shelves');
    const delivered = exits.length === 1 && exits[0].port === target &&
      exits[0].time - run.start <= 2.5 && exits[0].speed > 0;
    call.ok = run.pass && run.exit.side === old && (cut ? exits.length === 0 : delivered);
    old = opposite(old);
  }
  return {hz,bit,word,control,calls};
}

export const words = Array.from({length:16},(_,n) =>
  n.toString(2).padStart(4,'0').replaceAll('0','S').replaceAll('1','T'));
