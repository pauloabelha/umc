// The last physical merge on the barrel inlet. Source.origin is the pivot
// in 40 mm cells. The M-03 installer takes a neck center in metres.
import {installMerge} from '../merge/installer.mjs';
import {instance} from '../mechanisms/assembly.mjs';
import {pitch} from './dynamics.mjs';
import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';
const link = elaborateRoom().routes.find((w) => w.from === 'merge3.out');
if (link.to !== 'B.in') throw Error('The shared room no longer feeds B from merge3');
const board = instance('merge', 'merge3'),
  barrel = instance('barrel', 'B');

// Transverse vertex radius at the final lip on the three-level return banks.
export const returnThroat = 0.019;

export function barrelFeed({
  x = -0.012,
  y = 0.072,
  cut = null,
  distance = 0.14,
  throat,
  leftExtension = 0,
} = {}) {
  return (world, source) => {
    const origin = source.origin.map((n, i) => n * pitch + [x, y, 0][i]);
    const {entry, geometry} = installMerge(world, {id: 'merge3', origin, cut, throat, leftExtension});
    const children = board.children.filter((c) => geometry.some((s) => s.id === c.id));
    const edges = [
      ...board.edges,
      {from: Object.keys(board.exits)[0], to: barrel.entries.in, route: link.id},
    ];
    const neck = origin.map((v) => v / pitch);
    return {
      geometry,
      board: {children, edges, entries: board.entries},
      neck,
      release(inlet, offset = 0) {
        if (!['left', 'right'].includes(inlet)) throw Error('Unknown merge3 inlet');
        return {
          position: entry(inlet === 'left' ? -1 : 1, offset * pitch, distance),
          velocity: [0, 0, 0],
        };
      },
      observe(ball, prev, q, tick) {
        if (
          !ball.merge &&
          prev[1] >= neck[1] &&
          q[1] < neck[1] &&
          Math.hypot(q[0] - neck[0], q[2] - neck[2]) * pitch < 0.023
        )
          ball.merge = {tick, position: q, port: 'merge3.out'};
      },
    };
  };
}
