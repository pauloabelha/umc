import {createPoweredRoomPhysics} from './shared-physics/room.mjs';
import {createCompactRoom} from './compact-room/index.mjs';

// One installation choice drives the wiring inspector and both VTech windows.
// A new installation always starts with an empty tray and stationary levers.
export function installRoom(bit, layout) {
  if (layout === 'compact') return createCompactRoom({bit});
  if (layout === 'reference') return createPoweredRoomPhysics({bit});
  throw Error('Unknown shared bit installation ' + layout);
}
