import {connectedProfile, rfProfile, sharedProfiles} from './library/installation.mjs';
import {boardParts, boardView} from './connected/display.mjs';
import {createBoardSemantics} from './connected/semantic.mjs';
import {createRoomSemantics} from './shared-physics/semantic.mjs';
import {jointRoom} from './joint-room/contract.mjs';
import {poweredRoom} from './library/powered.mjs';

export {installRoom} from './library/installation.mjs';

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
          'Both banks can be busy together. The taller receiver rim at X and the barrel balance still need physical measurements.',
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

function boardReport({rooms, links}) {
  const wheels = (exp) => exp.bodies.filter(body => body.drive).length;
  const returns = rooms.reduce((n, room) => n + wheels(room.returnExp), 0);
  const bridges = links.filter((link) => link.from);
  const lifts = bridges.reduce((n, link) => n + wheels(link.exp), 0);
  return {
    title: returns + lifts + ' powered wheels',
    notes: [
      returns +
        ' serve the returns inside the shared bits. The remaining ' +
        lifts +
        ' connect the rooms.',
      'This counts the installed wheels. A minimum has yet to be established.',
    ],
    routes: bridges.map(({from, to, exp}) => [from, wheels(exp) + ' wheels', to].join(' → ')),
  };
}

function roomParts(model) {
  const {board, geometry, display, radius, transforms, returnExp} = model;
  const routes = model.routes.map(({port, join, exp}) => {
    const parts = exp.parts.map(({id, kind}) => ({id, kind}));
    if (!join) return {port, parts};
    // The passive guide belongs to the return it feeds. Its two
    // presenting outlets come from the installed wiring.
    const sources = model.topology.routes
      .filter(({to}) => to.startsWith(join.id + '.'))
      .map(({from}) => from);
    return {port, sources, parts: [{id: join.id, kind: join.component.name}, ...parts]};
  });
  return {board, geometry, display, radius, transforms, returnExp, routes};
}

// Both a live bench and the detached inspector reconstruct the same
// component. A profile declares its own geometry, state projection and
// optional marker session. Only a rigid-body session can claim physics.
const board = {
  parts: boardParts,
  view: boardView,
  report: boardReport,
  describe: (profile, semantic) => (semantic ? 'Markers show leaf contacts.' : profile.caption)
    + ' Prepare loads a B in each room. Run releases one C.',
};
const room = {
  parts: roomParts,
  view: rig => rig.snapshot(),
  report: returnReport,
  describe: (profile, semantic) => semantic
    ? 'Each marker identifies the contacted part. B must return before the next request.'
    : profile.caption,
  markers: (model, input) => createRoomSemantics(model, input, model.localComponent ?? model.component),
};
const profiles = new Map([
  {...board, ...connectedProfile, markers: createBoardSemantics},
  {...board, ...rfProfile},
  ...sharedProfiles.map(profile => ({...room, ...profile})),
].map(profile => [profile.layout, Object.freeze(profile)]));

async function open(input, layout, id) {
  const profile = profiles.get(layout);
  if (!profile) throw Error('Unknown installation ' + layout);
  const component = await profile.restore(input, id);
  const model = await component.physics({layout});
  return {profile, model, component};
}

export async function inspectInstallation(input, layout, id) {
  const {profile, model} = await open(input, layout, id);
  try {
    return {node: model.component, report: profile.report(model)};
  } finally {
    model.dispose();
  }
}

export async function openBench(input, layout, semantic, ports, request, id) {
  const {profile, model, component} = await open(input, layout, id);
  let closed = false;
  const dispose = () => {
    if (closed) return;
    closed = true;
    model.dispose();
  };
  try {
    if (component.probe.request !== request || !Array.isArray(ports) ||
        ports.length !== component.inputs.length || component.inputs.some((p, i) => ports[i] !== p))
      throw Error('Mismatched worker interface');
    if (semantic && !profile.markers) throw Error('No marker session for ' + layout);
    const parts = profile.parts(model);
    parts.caption = profile.describe(profile, semantic);
    const rig = semantic ? profile.markers(model, input) : model;
    // Marker sessions have taken the initial transforms. They must never
    // advance a dormant physical world, or keep it alive during playback.
    if (semantic) dispose();
    return {
      parts, rig, ...component.admissions(rig),
      observe() {
        const view = profile.view(rig);
        if (profile.reading) view.reading = profile.reading(view.word);
        return view;
      },
      dispose,
    };
  } catch (error) {
    dispose();
    throw error;
  }
}
