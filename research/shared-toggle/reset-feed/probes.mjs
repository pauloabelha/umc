// Exploratory failures and successes, before adding the receiving tracks.
import {straightTrack} from '../../../src/components/straight-track.js';
import {Circuit} from '../../../src/circuit.js';
import {fixture} from '../transverse/model.mjs';

console.log('from,speed_m_s,initial_bit,gate_exit,flips,final_bit');
for (const from of ['right','left']) {
  const right = from === 'right';
  const pose = right ? {position:[.42,.12,.0815],yaw:Math.PI} : {position:[-.24,.12,.0815]};
  const track = straightTrack().instantiate('feed',pose);
  const speeds = right ? [.10,.20,.30,.40] : [.40,.43,.46,.50,.55,.60];
  for (const speed of speeds) for (const bit of ['left','right']) {
    const scene = await fixture(bit,960,new Circuit([track]).bodies());
    try {
      const run = scene.measure([right ? .22 : -.22,.1311,.0815],undefined,[right ? -speed : speed,0,0],3);
      const after = run.final < -.35 ? 0 : run.final > .35 ? 1 : '?';
      console.log([from,speed,Number(bit==='right'),run.exit?.side ?? 'miss',run.flips,after].join(','));
    } finally {
      scene.dispose();
    }
  }
}
