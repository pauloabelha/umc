// Connected experiments inside one shared room. A run never dispatches a
// marble to a port. It watches the same sphere fall, roll, tip and collide.
import R from '@dimforge/rapier3d-compat';
import {DT} from '../../m56/physics.mjs';
import {GRAVITY, PITCH} from '../../m56/catalog.mjs';
import {instance} from '../mechanisms/assembly.mjs';

import {elaborateRoom} from '../../../papers/umc-course/engine/room-topology.mjs';
import {installM18, barrelSettings, trayProfile, barrelGeometry, inTray} from '../m18/dynamics.mjs';
import {installBit} from './bit.mjs';
import {installSorter, cells, metres, localPosition} from './sorter.mjs';

export const radius = 0.0108 / PITCH;
const zero = [0, 0, 0],
  identity = [0, 0, 0, 1];
const relative = (q, origin) => q.map((v, i) => v - origin[i]);
const canonical = elaborateRoom();

// Expand a sequence of component observations through the canonical fan-ins.
// This is a postcondition only. No trajectory is generated from these routes.
export function expectedCrossings(...outputs) {
  return outputs
    .flatMap((port) => canonical.chains.get(port).map((id) => canonical.routes[id].from))
    .filter((port) => port !== 'L.out' && port !== 'S.out')
    .join(' ');
}
export const boundaryExit = (port) =>
  canonical.routes.find((edge) => edge.from === port)?.to.split('.')[0];

export function experiment(id, names, topology = canonical, banks = []) {
  const children = [],
    edges = [],
    ports = new Map();
  for (const name of names) {
    const piece = topology.pieces.find((p) => p.id === name);
    // A passive join is already in the transport inventory. Its input and
    // output are real sockets, with no hidden left/right feed or bowl.
    if (banks.some((r) => r.join?.id === name)) {
      for (const port of [...piece.inputs, ...piece.outputs])
        ports.set(name + '.' + port, name + '.' + port);
      continue;
    }
    const module =
      piece.role === 'barrel'
        ? instance('barrel', name)
        : piece.role === 'sorter'
          ? instance('magnetic', name)
          : piece.role === 'merge'
            ? instance('merge', name)
            : null;
    if (!module) {
      children.push({id: name, kind: 'M-08'});
      for (const port of [...piece.inputs, ...piece.outputs])
        ports.set(name + '.' + port, name + '.' + port);
      continue;
    }
    children.push(...module.children);
    edges.push(...module.edges);
    for (const [k, v] of Object.entries(module.entries)) ports.set(name + '.' + k, v);
    for (const [k, v] of Object.entries(module.exits)) ports.set(name + '.' + v, k);
  }
  const entries = {},
    exits = {};
  for (const wire of topology.routes) {
    const from = ports.get(wire.from),
      to = ports.get(wire.to);
    const bank = banks.find((b) => b.port === wire.from);
    if (bank) {
      const {parts, connections} = bank.exp;
      const endpoint = (e) => e.component + '.' + e.port;
      edges.push({from, to: parts[0].id + '.in', route: wire.id});
      for (const link of connections) edges.push({from: endpoint(link.from), to: endpoint(link.to)});
      edges.push({from: parts.at(-1).id + '.out', to});
    } else if (from && to) edges.push({from, to, route: wire.id});
    else if (to) entries[wire.to.split('.')[1]] = to;
    else if (from) exits[from] = wire.from;
  }
  return {id, children, edges, entries, exits};
}
export const sharedBoard = experiment('BX', ['B', 'X']);
export const phaseBoard = experiment('BX-CH', ['B', 'X', 'C', 'H']);
export const branchBoard = experiment('D-S', ['D', 'S0', 'S1']);

export function createWorld() {
  const world = new R.World({x: 0, y: -GRAVITY, z: 0});
  world.timestep = DT;
  world.numSolverIterations = 12;
  world.integrationParameters.lengthUnit = 0.1;
  return world;
}

export function buildBarrel(world, settings = {}, cut = null, fieldOff = false) {
  const {gap, nearShift, mouth, width, drop, rim, rimSegments, ...tuning} = {
    ...barrelLayout,
    ...settings,
  };
  const x = installSorter(world, 'X', {nearShift, omitted: cut, fieldOff, rim, rimSegments});
  const y = barrelSettings.receiverY - drop;
  const origin = relative(x.strip.origin, [4, y + gap, 0]);
  const assembly = installM18(world, {
    ...barrelSettings,
    mouth,
    receiverDrop: drop,
    receiverWidth: width,
    ...tuning,
    position: metres(origin),
    omitReceiver: cut === 'B/receiver',
  });
  const {tray, p, port} = assembly;
  const geometry = barrelGeometry(assembly);
  const transform = {position: origin, rotation: identity};
  const local = (q) => relative(q, origin);
  const pose = () => ({position: local(localPosition(tray)), rotation: Object.values(tray.rotation())});
  const entry = metres(port.in.map((v, i) => v + origin[i]));
  return {
    origin,
    geometry,
    transforms: {'B/tray': transform, 'B/receiver': transform},
    display: {'B/tray': trayProfile(p)},
    sorters: [x],
    entry,
    mover: tray,
    angle: assembly.angle,
    pose,
    poseKey: 'B/tray',
    held(q) {
      return inTray(local(q));
    },
    crossing(prev, q) {
      const [a, b, c] = local(q);
      if (local(prev)[0] < 4 && a >= 4 && b > y - 0.2 && b < y + 0.55 && Math.abs(c) < width / 2)
        return 'B.out';
      return null;
    },
  };
}

export function buildBranch(world, bit, settings = {}, cut = null, fieldOff = false, origin = zero) {
  const {gap, lateral, forward, nearShift} = {...branchLayout, ...settings};
  const d = installBit(world, {
    bit,
    origin,
    cut: cut === 'D.left' ? 'left' : cut === 'D.right' ? 'right' : null,
  });
  const sorters = ['left', 'right'].map((side, i) => {
    const [x, y, z] = cells(d.ports[side]);
    return installSorter(world, 'S' + i, {
      alongZ: true,
      throat: [x + (i ? lateral : -lateral), y + gap, z + forward],
      nearShift,
      omitted: cut,
      fieldOff,
    });
  });
  const profile = {bodies: d.bodies, origin, entry: d.ports.entry};
  const geometry = d.geometry.map((s) => ({...s, id: 'D', bodyId: s.id}));
  const pose = () => ({position: localPosition(d.rocker), rotation: Object.values(d.rocker.rotation())});
  const [x, y, z] = cells(d.ports.right);
  return {
    geometry,
    transforms: {},
    display: {D: profile},
    sorters,
    mover: d.rocker,
    pose,
    poseKey: 'D',
    angle: d.angle,
    word: d.pose,
    entry: d.ports.entry,
    origin,
    d,
    crossing(prev, q) {
      if (
        prev[2] < z &&
        q[2] >= z &&
        Math.abs(Math.abs(q[0] - origin[0] / PITCH) - (x - origin[0] / PITCH)) < 0.6 &&
        q[1] > y &&
        q[1] < y + 0.92
      )
        return q[0] > origin[0] / PITCH ? 'D.right' : 'D.left';
      return null;
    },
  };
}

export function attachPhases(world, sorter, {advance = 0.9, below = 0.2} = {}, cut = null) {
  const records = [],
    geometry = [],
    display = {};
  for (const [id, port, side] of [
    ['C', 'control', 1],
    ['H', 'helper', -1],
  ]) {
    const [x, y, z] = sorter.ports[port];
    const origin = metres([x + side * advance, y - below - 4.28 * 1.5, z]);
    if (cut === id + '.in') continue;
    const d = installBit(world, {
      id,
      bit: 1,
      origin,
      cut: cut === 'H.data' && id === 'H' ? 'left' : null,
    });
    display[id] = {bodies: d.bodies, origin, entry: d.ports.entry};
    geometry.push(...d.geometry.map((s) => ({...s, id, bodyId: s.id})));
    const [lx, ly, lz] = cells(d.ports.left),
      rx = cells(d.ports.right)[0];
    records.push({id, port, d, lx, ly, lz, rx});
  }
  function crossing(prev, q) {
    for (const {id, lx, ly, lz, rx} of records) {
      if (prev[2] < lz && q[2] >= lz && q[1] > ly && q[1] < ly + 0.92) {
        if (Math.abs(q[0] - lx) < 0.6) return id + (id === 'H' ? '.data' : '.return');
        if (Math.abs(q[0] - rx) < 0.6) return id + (id === 'H' ? '.return' : '.exit');
      }
    }
    return null;
  }
  return {
    geometry,
    display,
    crossing,
    records,
    poses: () =>
      Object.fromEntries(
        records.map(({id, d}) => [
          id,
          {position: localPosition(d.rocker), rotation: Object.values(d.rocker.rotation())},
        ]),
      ),
    words: () => Object.fromEntries(records.map(({id, d}) => [id, d.pose()])),
    ready: () =>
      records.every(
        ({d}) => Math.abs(d.rocker.angvel().z) < 0.15 && Math.abs(Math.abs(d.angle()) - 0.4) < 0.03,
      ),
  };
}

export const branchLayout = Object.freeze({gap: 0.6, lateral: 0.225, forward: 0.2, nearShift: 0.4});
export const barrelLayout = Object.freeze({
  width: 0.9,
  drop: 0.15,
  gap: 0.6,
  mouth: 0.6,
  nearShift: 0.4,
});

export function admit(world, material, position, velocity = zero) {
  const mass = material === 'B' ? 0.002 : 0.004;
  const body = world.createRigidBody(
    R.RigidBodyDesc.dynamic()
      .setTranslation(...position)
      .setLinvel(...velocity)
      .setCanSleep(false)
      .setCcdEnabled(true),
  );
  const collider = world.createCollider(
    R.ColliderDesc.ball(radius * PITCH)
      .setMass(mass)
      .setFriction(0.1)
      .setRestitution(0),
    body,
  );
  return {body, collider, mass, material, prev: localPosition(body)};
}

export function advance(world, balls, sorters) {
  for (const ball of balls)
    if (ball.body && ball.material === 'C') {
      const f = {x: 0, y: 0, z: 0};
      for (const s of sorters) s.apply(f, ball.body, ball.mass);
      ball.body.resetForces(true);
      ball.body.addForce(f, true);
    }
  world.step();
}
