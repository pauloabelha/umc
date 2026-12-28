// The two lower M-56 outlets point along -Z. Run under the M-08 on an
// unpowered straight before lifting. Return on a separate elevated lane.
import {routeBuilder} from '../returns/route.mjs';

export function helperRoute(
  index,
  from,
  to,
  {lead = 0.38, bend = 0.09, count = index ? 14 : 18, extra = 0} = {},
) {
  const path = routeBuilder('S' + index, from, Math.PI / 2, bend);
  path.straight('lead', lead);
  path.lift(count);
  path.turn(1, 1); // +X
  if (extra) path.straight('lane', extra);
  path.turn(2, 1); // +Z
  path.descend('back', to[2] - path.z - (index ? bend : 2 * bend), path.y - to[1]);
  path.turn(3, 1); // −X
  path.straight('cross', path.x - to[0] - (index ? 0 : bend));
  if (!index) path.turn(4, -1); // +Z
  return path.finish(to);
}
