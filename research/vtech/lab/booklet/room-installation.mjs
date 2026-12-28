import {createSharedRoom} from './joint-room/bank.mjs';
import {jointRoom} from './joint-room/contract.mjs';
import {poweredRoom} from './library/powered.mjs';
import {createPoweredRoomPhysics} from './shared-physics/room.mjs';
import {createCompactRoom} from './compact-room/index.mjs';

// One installation choice drives the wiring inspector and both VTech windows.
// A new installation always starts with an empty tray and stationary levers.
export function installRoom(bit, layout) {
  if (layout === 'shared') return createSharedRoom(bit);
  if (layout === 'compact') return createCompactRoom({bit});
  if (layout === 'reference') return createPoweredRoomPhysics({bit});
  throw Error('Unknown shared bit installation ' + layout);
}

// Respect the installed reassociation in both the worker and the inspector.
export function installedComponent(bit, rig) {
  return rig.topology ? jointRoom(bit, rig.routes, rig.topology) : poweredRoom(bit, rig.routes);
}

// Report the chosen installation, including any reassociated passive joins.
// The page only renders the same optional report as for other components.
export function returnReport(rig) {
  const {routes, returnExp, topology} = rig;
  const lifts = returnExp.bodies.filter((body) => body.drive).length;
  const shared = routes.some((r) => r.join);
  return {
    title: lifts + ' powered wheels · ' + routes.length + ' returns',
    notes: shared
      ? [
          'S0 and S1 are alternatives. C must return before the barrel can release B toward H. Each pair can share one lift bank.',
          'The two banks can be busy together. A Blind request can still fail at the separator.',
        ]
      : [
          'Each outlet has a separate return. Choose the shared layout to compare how the same four outlets use two banks.',
        ],
    routes: routes.map(({port, join, exp}) => {
      const from = join
        ? topology.routes
            .filter((e) => e.to.startsWith(join.id + '.'))
            .map((e) => e.from)
            .join(' + ')
        : port;
      const count = exp.bodies.filter((b) => b.drive).length;
      const sink = topology?.routes.find((r) => r.from === port)?.to;
      return [from, count + ' wheels', sink].filter(Boolean).join(' → ');
    }),
  };
}
