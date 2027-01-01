// Read-only projection of a Builder installation. The existing scene uses
// 40 mm cells for socket frames and metres for the tracks nested in them.
import {cells} from '../shared-physics/sorter.mjs';

const shift = (p, delta) => p.map((v, i) => v + delta[i]);
const move = ({id, offset}, body) => ({
  ...body,
  id: id + '/' + body.id,
  position: body.position && shift(body.position, offset),
});

export function boardParts({component, rooms, links}) {
  const board = {id: component.id, children: []};
  const held = (state) => state.held ?? Object.values(state.children).flatMap(held);
  const initial = component.initialState();
  const geometry = [],
    display = {},
    transforms = {},
    slots = [];
  const parts = [],
    bodies = [],
    shortNames = {},
    tokenNames = {};
  const index = new Map(),
    byName = new Map(),
    core = new Set();
  const section = (key, ids, info) => {
    byName.set(key, {key, ids, ...info});
    for (const id of ids) {
      if (index.has(id)) throw Error('Repeated board part ' + id);
      index.set(id, key);
    }
  };
  for (const room of rooms) {
    const prefix = room.id + '/';
    const ids = [];
    const offset = cells(room.offset);
    for (const {id: localId, kind} of room.board.children) {
      const id = prefix + localId;
      const frame = room.transforms[localId];
      board.children.push({id, localId, kind});
      transforms[id] = {...frame, position: frame?.position ? shift(frame.position, offset) : offset};
      display[id] = room.display[localId];
      ids.push(id);
      core.add(id);
    }
    for (const shape of room.geometry) geometry.push({...shape, id: prefix + shape.id});
    for (const part of room.returnExp.parts) {
      const id = prefix + part.id;
      parts.push({...part, id});
      ids.push(id);
    }
    for (const body of room.returnExp.bodies)
      bodies.push({...move(room, body), owner: prefix + body.owner});
    for (const {id, material} of held(initial.children[room.id])) {
      slots.push({key: id, material});
      tokenNames[id] = material + ' · ' + room.id;
    }
    shortNames[prefix + 'B/tray'] = 'tray';
    section(room.id, ids, {
      name: room.id,
      note: room.id + ' · Shared bit and its returns',
      direction: [5, 6, -7],
    });
  }
  const {request} = component.probe;
  slots.push({key: request, material: request});
  for (const {id, exp, from, to} of links) {
    parts.push(...exp.parts);
    bodies.push(...exp.bodies);
    const name = from ? from + ' → ' + to : id;
    section(
      id,
      exp.parts.map((part) => part.id),
      {name, note: name, material: request},
    );
  }
  const scope = {
    core,
    index,
    byName,
    shortNames,
    tokenNames,
    selectorLabel: 'Board route',
    selectorTitle: 'Routes',
    coreNote: 'Shared bits without their returns. Choose All tracks for the complete board.',
    flat: {portrait: [0, 1, 0.0001], landscape: [-0.0001, 1, 0]},
    overview: {portrait: [-4, 6, 10], landscape: [-12, 9, 3]},
  };
  return {
    board,
    geometry,
    display,
    transforms,
    slots,
    scope,
    radius: rooms[0].radius,
    returnExp: {parts, bodies},
  };
}

export function boardView(rig) {
  const snapshot = rig.snapshot();
  const poses = {},
    mechanisms = [...(snapshot.mechanisms ?? [])];
  for (const [i, frame] of snapshot.rooms.entries()) {
    const room = rig.rooms[i];
    for (const [key, pose] of Object.entries(frame.poses)) poses[room.id + '/' + key] = pose;
    for (const body of frame.mechanisms) mechanisms.push(move(room, body));
  }
  const balls = snapshot.balls.map(({id, material, position, at}) => ({
    id,
    material,
    key: material === rig.component.probe.request ? material : id,
    position: position && cells(position),
    at,
  }));
  return {
    poses,
    mechanisms,
    word: snapshot.word,
    ...(rig.component.id==='RF'?{xy:String(snapshot.word&1)+String((snapshot.word>>1)&1), digit:(snapshot.word&1)^((snapshot.word>>1)&1)}:{}),
    width: rig.rooms.length,
    balls,
    activeIds: snapshot.activeIds,
  };
}
