import {installMerge} from './installer.mjs';
import {candidate} from '../m08/ripple.mjs';
import {u} from '../m08/assembly.mjs';
import {instance} from '../mechanisms/assembly.mjs';
import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';

const board = instance('merge', 'merge4');
const link = elaborateRoom().routes.find((w) => w.from === 'merge4.out');
if (link.to !== 'D.in') throw Error('The shared room no longer feeds D from merge4');

export function mergeFeed({
  height = 0.01,
  yaw = 0,
  offset = 0,
  distance = 0.14,
  cut = null,
  origin: base = [0, 0, 0],
} = {}) {
  return (world) => {
    const origin = [base[0], base[1] + candidate.top * u + height, base[2]];
    const {entry, geometry, frames} = installMerge(world, {id: 'merge4', origin, yaw, cut});
    const children = board.children.filter((c) => c.id !== 'merge4/' + cut);
    const edges = [...board.edges, {from: Object.keys(board.exits)[0], to: link.to, route: link.id}];
    const neck = origin[1] / 0.04;
    return {
      origin,
      geometry,
      frames,
      board: {children, entries: board.entries, edges},
      neck,
      observe(ball, prev, q, tick) {
        if (
          prev[1] >= neck &&
          q[1] < neck &&
          Math.hypot(q[0] - base[0] / 0.04, q[2] - base[2] / 0.04) < 0.023 / 0.04
        )
          ball.merge = {port: 'merge4.out', tick, position: q};
      },
      release(inlet, delta = 0) {
        if (!['left', 'right'].includes(inlet)) throw Error('Unknown merge4 inlet');
        return {
          position: entry(inlet === 'left' ? -1 : 1, offset + delta * 0.04, distance),
          velocity: [0, 0, 0],
        };
      },
    };
  };
}
