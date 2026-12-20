import {makeExperiment} from '../../../src/simulator/catalog.js';
import {physicalWorld} from '../../../src/backends/physical.js';

export const rates = [960, 1920];
export const starts = ['left', 'right'];
export const opposite = side => side === 'left' ? 'right' : 'left';
export const hinge = s => {
  const [,, z, w] = s.mechanisms.find(m => m.id === 'gate/rocker').rotation;
  return 2 * Math.atan2(z, w);
};

export function crossing(a, b, axis, level, sign) {
  const dist = v => sign * (v.position[axis] - level);
  if (dist(a) >= 0 || dist(b) < 0) return null;
  const t = -dist(a) / (dist(b) - dist(a));
  const mix = (x, y) => x + t * (y - x);
  return {
    time: mix(a.time, b.time),
    mm: a.position.map((x,i) => 1000 * mix(x,b.position[i])),
    velocity: a.velocity.map((x,i) => mix(x,b.velocity[i])),
  };
}

export async function fixture(initialState, hz, extras = []) {
  const {circuit, marble} = makeExperiment({component:'t-gate', scale:1, initialState});
  const scene = extras.length ? {
    physicalSupported:true, scale:1, bodies:() => [...circuit.bodies(), ...extras],
  } : circuit;
  const world = await physicalWorld(scene, {timestep:1/hz});
  let first = true;
  return {
    dispose: () => world.dispose(),
    measure(position, observe = () => {}, velocity = [0,0,0], duration = 0) {
      if (first) world.addMarble({...marble, position:position ?? marble.position, velocity});
      else world.releaseMarble(marble.id, position ?? marble.position, velocity);
      first = false;
      let a = world.snapshot(marble.id);
      const start = a.time;
      const initial = hinge(a);
      let exit = null;
      let flips = 0;
      let last = Math.sign(initial);
      let atExit;
      for (let i=0; i<Math.max(3,duration)*hz; ++i) {
        world.step();
        const b = world.snapshot(marble.id);
        const sign = Math.sign(hinge(b)) || last;
        if (sign !== last) flips++;
        last = sign;
        if (!exit) {
          for (const side of starts) {
            const dir = side === 'left' ? -1 : 1;
            const point = crossing(a,b,0,dir < 0 ? 0 : .18,dir);
            if (point) {
              exit = {...point, side};
              atExit = hinge(b);
              break;
            }
          }
        }
        observe(a,b);
        a = b;
        if (duration ? i+1 >= hz * duration : (exit ? b.time >= exit.time + .25 : b.time >= start + 2)) break;
      }
      const expected = initial < 0 ? 'left' : 'right';
      const dir = initial < 0 ? -1 : 1;
      const pass = !!exit && exit.time - start <= 2 && exit.side === expected &&
        exit.mm[1] > 0 && exit.mm[1] < 50 && dir * exit.velocity[0] > 0 &&
        flips === 1 && dir * atExit < 0 && dir * hinge(a) <= -.35;
      return {start, initial, exit, atExit, flips, end:a.time, final:hinge(a), pass};
    }
  };
}
