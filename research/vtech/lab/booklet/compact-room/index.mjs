import {returnThroat} from '../m18/feed.mjs';
import {createPoweredRoomPhysics} from '../shared-physics/room.mjs';

// Nominal merge3 bed y = 360 mm. Match the two highest collector lips
// to C's 4-wheel return and S0's 6-wheel return after its single drop.
// The last few digits preserve the existing rocker receiver coordinates.
export const stack = Object.freeze({dy: 0.1320012987012987, lower: 0.0194025974025974, compact: true});
// Transverse radius on the higher collector at (−4, +72) mm.
export function createCompactRoom({bit = 0, cut = null, delay = 0, throat = returnThroat} = {}) {
  return createPoweredRoomPhysics({bit, cut, power: {...stack, delay, throat}});
}
