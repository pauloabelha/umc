import {installMerge} from '../merge/installer.mjs';
import {instance} from '../mechanisms/assembly.mjs';
import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';

const plan = elaborateRoom();
export function installStack(
  world,
  m3,
  {dx = 0.13, dy = 0.135, cut = null, offset = 0, lower = 0, omit = [], topology = plan} = {},
) {
  const [x, y, z] = m3;
  const origins = [
    [x - 2 * dx, y + 2 * dy, z],
    [x + offset, y + 2 * dy - lower, z],
    [x - dx, y + dy, z],
  ];
  return origins.flatMap((origin, i) => {
    if (omit.includes(i)) return [];
    const id = 'merge' + i,
      yaw = i === 1 ? Math.PI / 2 : 0;
    const link = topology.routes.find((w) => w.from === id + '.out');
    const {children, entries, edges, exits} = instance('merge', id);
    const [target, inlet] = link.to.split('.');
    const edge = {
      from: Object.keys(exits)[0],
      to: instance('merge', target).entries[inlet],
      route: link.id,
    };
    const omitted = cut?.startsWith(id + '/') ? cut.split('/')[1].split('.')[0] : null;
    const rig = installMerge(world, {id, origin, yaw, cut: omitted});
    const board = {
      children: children.filter((c) => c.id !== id + '/' + omitted),
      entries,
      edges: [...edges, edge],
    };
    return {id, origin, yaw, board, ...rig};
  });
}
