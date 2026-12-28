import {routeBuilder} from './route.mjs';

// H.right faces +Z. Lead past C's lower feed, bank west, rise, then
// return east above the leads. The final bend aims down −Z at merge1.
// Align the +X walls at the 60 mm rail → 35 mm merge ramp transition.
export function makeH(from, mouth, {lead = 0.3, first = 0.09, bend = 0.09} = {}) {
  const to = mouth.slice();
  to[0] -= (0.06 - 0.035) / 2;
  const path = routeBuilder('H', from, -Math.PI / 2, bend);
  path.straight('lead', lead);
  path.turn(0, 1, first); // +Z to −X
  path.lift(13);
  path.turn(1, -1); // +Z
  path.turn(2, -1); // +X
  path.descend('back', to[0] - path.x - bend, path.y - to[1]);
  path.turn(3, -1); // −Z
  path.straight('tail', path.z - to[2]);
  return path.finish(to);
}
