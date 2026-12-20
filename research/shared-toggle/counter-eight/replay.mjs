import {run} from './fixture.mjs';

// Return track coordinates are local to the three bends in the taper.
const checkpoints = [
  ['south', 'south', 2, -1], ['east', 'east', 0, 1],
  ['eastern-end', 'turn', 0, 1], ['north', 'north', 2, 1],
];

function waypoint(a, b, route, index) {
  const [name, key, axis, direction] = checkpoints[index];
  const point = route.points[route.index[key]];
  const d = (a.position[axis] - point[axis]) * direction;
  const e = (b.position[axis] - point[axis]) * direction;
  if (!(d < 0 && e >= 0)) return null;
  const fraction = -d / (e - d);
  const offset = a.position.map((v,i) => v - point[i] + fraction * (b.position[i] - v));
  if (Math.abs(offset[2-axis]) >= .030 || offset[1] <= .004 || offset[1] >= .035) return null;
  return {name, timeBracket:[a.time,b.time], offset, velocity:b.velocity};
}

function monitor({initial, hz, control, world, id, before, read, mouths, terminalPort,
    crestPort, tier2in, tier2out, tier3in, tier3out, tier4in, tier4out, sampleCrossing, incoming, route}) {
  const ports = [...mouths, ['collector', terminalPort], ['crest1', crestPort],
    ['inlet2', tier2in], ['crest2', tier2out], ['inlet3', tier3in], ['crest3', tier3out],
    ['inlet4', tier4in], ['crest4', tier4out]];
  const events = [], changes = [], holds = [];
  let count = 0, lastExit = 0, stage = -1;
  let reason;
  for (let tick = 1; ; tick++) {
    world.step();
    const now = world.snapshot(id);
    if (now.id !== id || ![...now.position,...now.velocity].every(Number.isFinite)) {
      throw Error('Lost physical marble');
    }
    const state = read(now);
    if (state !== read(before)) changes.push([tick, state]);
    for (const [name, port] of ports) {
      if (before.position[0] <= port.position[0] || now.position[0] > port.position[0]) continue;
      const hit = sampleCrossing(before,now,port);
      if (!hit) continue;
      events.push({name,tick,state,...hit});
      if (name === 'collector') {
        count++;
        lastExit = tick;
        console.error(initial, hz, control, 'collector', count, 'state', state, 't', now.time);
      }
      if (name === 'crest4') stage = 0;
    }
    if (stage >= 0 && stage < checkpoints.length) {
      const hit = waypoint(before, now, route, stage);
      if (hit) {
        events.push({...hit, tick, state});
        stage++;
      }
    }
    const reader = incoming(before, now);
    if (reader) {
      events.push({name:'reader',tick,...reader});
      stage = -1;
    }
    if (count > 0 && tick === lastExit + hz/4) holds.push({tick, state});
    before = now;
    if (now.position[1] < -.65) reason = 'fall';
    else if (count >= 8 && tick === lastExit + hz/4) reason = 'eighth-hold';
    else if (tick - lastExit >= 48*hz) reason = 'timeout';
    if (reason) break;
  }
  return {initial,hz,control,events,changes,holds,reason,last:before};
}

const [, , , start, rate, control] = process.argv;
if (!['0','1','2','3'].includes(start) || !['960','1920'].includes(rate) ||
    !['intact','return-cut'].includes(control)) throw Error('Expected UMC root, initial, hz, control');
console.log(JSON.stringify(await run(monitor, Number(start), Number(rate), control)));
