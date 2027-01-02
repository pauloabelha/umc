// Place the 5716 fixture in an existing gravity world. Take physical shapes,
// material properties and the field samples directly from the isolated lab.
// The master fixture is never stepped or given any marbles.
import R from '@dimforge/rapier3d-compat';
import {createLab, addStripForce} from '../../m56/physics.mjs';
import {PITCH, colors} from '../../m56/catalog.mjs';
import {observedPort} from '../../m56/trial-receipt.mjs';
import protocol from '../../m56/basin-protocol.json' with {type: 'json'};
const p = protocol.center;
const names = {'M-56': 'strip', 'T-17': 'near', 'B-01': 'far'};
const suffix = (label) => names[label.slice(0, 4)];
let source;
function template() {
  if (source) return source;
  const master = createLab('m56', {...p, sourceHandoff: 'b01'});
  try {
    const {strip} = master;
    const shapes = master.shapes.filter((s) => s.kind === 'box' && suffix(s.id));
    const parts = [];
    for (const [h, label] of master.colliderLabels) {
      if (!suffix(label)) continue; // no test bench
      const c = master.world.getCollider(h);
      parts.push({
        label,
        position: c.translation(),
        rotation: c.rotation(),
        half: Object.values(c.halfExtents()),
        friction: c.friction(),
        restitution: c.restitution(),
      });
    }
    source = {shapes, parts, strip, bed: strip.p(strip.span, 0)[1] - p.receiverClearance};
    return source;
  } finally {
    master.free();
  }
}
export const cells = (a) => a.map((x) => x / PITCH);
export const metres = (a) => a.map((x) => x * PITCH);
export const xyz = (body) => Object.values(body.translation());
export const localPosition = (body) => cells(xyz(body));
export function installSorter(
  world,
  id,
  {
    throat,
    alongZ = false,
    omitted = null,
    fieldOff = false,
    nearShift = 0,
    rim,
    rimSegments = [1, 2],
  } = {},
) {
  const {strip, shapes, parts, bed} = template();
  const rotate = ([x, y, z]) => (alongZ ? [-z, y, x] : [x, y, z]);
  const r = rotate(strip.origin);
  const position = throat ? throat.map((x, i) => x - r[i]) : [0, 0, 0];
  const rotation = alongZ ? [0, -Math.SQRT1_2, 0, Math.SQRT1_2] : [0, 0, 0, 1];
  const toWorld = (a) => rotate(a).map((x, i) => x + position[i]);
  const local = (a) => {
    const [x, y, z] = a.map((x, i) => x - position[i]);
    return alongZ ? [z, y, -x] : [x, y, z];
  };
  const [x, y, z, w] = rotation;
  const fixed = world.createRigidBody(
    R.RigidBodyDesc.fixed()
      .setTranslation(...metres(position))
      .setRotation({x, y, z, w}),
  );
  const display = {},
    transforms = {},
    geometry = [];
  const translate = (part, a) => (part === 'near' ? [a[0] + nearShift, a[1], a[2]] : a);
  // Optional taller outside rim in the lower receiver. Grow the wall
  // along its local normal, preserving the bottom edge and both ports.
  if (rim !== undefined && !(rim >= 0.23 && rim <= 0.5)) throw Error('Invalid rim height');
  const revised = new Map();
  for (const original of shapes) {
    const key = id + '/' + suffix(original.id);
    if (omitted === key) continue;
    let s = original;
    const outer = rim > 0.23 && /^T-17.*\/wall([012])\/-1$/.exec(s.id);
    if (outer && rimSegments.includes(Number(outer[1]))) {
      const [yaw, roll] = s.rotation,
        [length, height, width] = s.size;
      const normal = [-Math.sin(roll) * Math.cos(yaw), Math.cos(roll), Math.sin(roll) * Math.sin(yaw)];
      const raised = (distance) => original.p.map((value, i) => value + normal[i] * distance);
      s = {...s, p: raised((rim - height) / 2), size: [length, rim, width]};
      revised.set(s.id, s);
      // The curved shell follows the original wall. Draw the extra
      // material separately. The collider itself stays a single solid.
      (display[key] ??= []).push({
        ...s,
        id: 'T-17 raised ' + s.id.split('/')[1],
        p: translate('near', raised(rim / 2)),
        size: [length, rim - height, width],
        physical: false,
      });
    }
    transforms[key] = {position, rotation};
    const at = translate(suffix(s.id), s.p);
    (display[key] ??= []).push({...s, p: at});
    if (s.physical)
      geometry.push({
        id: key,
        color: colors[s.color],
        position: at,
        size: s.size,
        yaw: s.rotation?.[0] ?? 0,
        roll: s.rotation?.[1] ?? s.rot ?? 0,
      });
  }
  const colliders = new Map();
  for (const c of parts) {
    const key = id + '/' + suffix(c.label);
    if (omitted === key) continue;
    const shape = revised.get(c.label);
    const half = shape ? metres(shape.size).map((v) => v / 2) : c.half;
    const at = shape?.p ?? cells(Object.values(c.position));
    const desc = R.ColliderDesc.cuboid(...half)
      .setTranslation(...metres(translate(suffix(c.label), at)))
      .setRotation(c.rotation)
      .setFriction(c.friction)
      .setRestitution(c.restitution);
    const collider = world.createCollider(desc, fixed);
    colliders.set(collider.handle, key);
  }
  const field = {spots: strip.spots.map(toWorld)};
  // Bodies may be translated as an assembly after installation. Only
  // the field samples are in world space. Sensor inputs stay room-local.
  function translateField(offset) {
    const delta = cells(offset);
    field.spots = field.spots.map((sample) => sample.map((v, i) => v + delta[i]));
  }
  function apply(force, body, mass) {
    if (!fieldOff && omitted !== id + '/strip')
      addStripForce(force, body.translation(), field, p.sigma, p.field, mass);
  }
  function observe(previous, current, velocity) {
    const a = local(previous),
      b = local(current),
      vx = alongZ ? velocity.z : velocity.x;
    if (observedPort(a, b, vx, bed, p) === 'far') return 'far';
    a[0] -= nearShift;
    b[0] -= nearShift;
    if (observedPort(a, b, vx, bed, p) === 'near') return 'near';
    return null;
  }
  const ports = {
    helper: toWorld([-1.45 + nearShift, 0.98, -1.78]),
    control: toWorld([3.35, bed - p.receiverDrop, 0]),
  };
  return {
    id,
    display,
    transforms,
    geometry,
    colliders,
    apply,
    translateField,
    observe,
    local,
    toWorld,
    strip,
    bed,
    ports,
    // These normals are the very planes used by observedPort (local ±X).
    // Positions are the candidate receiver beds in SI, not measured stock frames.
    frames:Object.fromEntries([['helper',-1],['control',1]].map(([name,sign])=>[name,{
      direction:'output',position:metres(ports[name]),normal:rotate([sign,0,0]),up:rotate([0,1,0])
    }])),
  };
}
