// Unmeasured pieces have a conservative grid reservation. This is an
// integral bound on solver surfaces, never a filled mask or a port datum.
import {Box3, Matrix4, Quaternion, Vector3} from 'three';
import {PITCH} from '../../catalog.mjs';

const bounds = new WeakMap();
// Older experiments use the catalogue default. A compact assembly carries
// its own scale on each immutable component, including its mounting pieces.
export function modelPitch(component) {
  const pitch = component.evidence?.dimensions?.cubePitch ?? PITCH;
  if (!Number.isFinite(pitch) || pitch <= 0) throw Error('Invalid cube pitch');
  return pitch;
}

export function modelEnvelope(component) {
  if (bounds.has(component)) return bounds.get(component);
  const pitch = modelPitch(component);
  const box = new Box3();
  function extend({position, rotation, shape, drive}, parent) {
    const m = new Matrix4().makeRotationFromQuaternion(new Quaternion(...(rotation ?? [0, 0, 0, 1])));
    m.setPosition(...position).premultiply(parent);
    if (drive?.kind === 'rotation') {
      // drivePose rotates around local Z. Enclose the continuous swept disk,
      // including the pocket walls at every motor phase.
      const local = new Box3();
      for (const ch of shape.children) {
        const half = new Vector3(...ch.shape.size).multiplyScalar(0.5);
        const frame = new Matrix4().makeRotationFromQuaternion(new Quaternion(...ch.rotation));
        frame.setPosition(...ch.position);
        const b = new Box3(half.clone().negate(), half).applyMatrix4(frame);
        const r = Math.hypot(...['x', 'y'].map((k) => Math.max(Math.abs(b.min[k]), Math.abs(b.max[k]))));
        local.union(new Box3(new Vector3(-r, -r, b.min.z), new Vector3(r, r, b.max.z)));
      }
      box.union(local.applyMatrix4(m));
    } else if (shape.kind === 'compound') for (const child of shape.children) extend(child, m);
    else if (shape.kind === 'box') {
      const h = new Vector3(...shape.size).multiplyScalar(0.5);
      box.union(new Box3(h.clone().negate(), h).applyMatrix4(m));
    } else if (shape.kind === 'trimesh') {
      const v = new Vector3();
      for (let i = 0; i < shape.vertices.length; i += 3)
        box.expandByPoint(v.fromArray(shape.vertices, i).applyMatrix4(m));
    } else throw Error('Missing bounds for ' + shape.kind);
  }
  for (const body of component.physical('extent').bodies) extend(body, new Matrix4());
  if (box.isEmpty()) throw Error('Empty model ' + component.name);
  const size = box
    .getSize(new Vector3())
    .toArray()
    .map((x) => Math.max(1, Math.ceil(x / pitch - 1e-9)));
  bounds.set(component, size);
  return size;
}
