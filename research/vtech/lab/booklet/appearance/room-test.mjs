import assert from 'node:assert/strict';
import * as T from 'three';
import {RoomAssembly3D} from '../../crystal-room-3d.mjs';
import {skinRecord, syncCamera} from './room.mjs';

const canvas = {width: 541, height: 412, addEventListener() {}};
const room = new RoomAssembly3D(canvas, {}, {compactSchematic: true, complementPose: true});
const ports = structuredClone(room.modelPorts);
let count = 0,
  railCount = 0;
for (const {p, variants} of room.staticPieces) {
  for (const record of variants) {
    if (p.role.startsWith('boundary')) {
      assert.equal(record.polys.length, 0);
      continue;
    }
    const mesh = skinRecord(record, p);
    assert.equal(mesh.name, record.id);
    if (p.stock === 'M-56') {
      const loops = mesh.getObjectsByProperty('name', 'Open buckle');
      const labels = mesh.getObjectsByProperty('name', 'Direction tape');
      assert.equal(loops.length, 2, record.id);
      assert.equal(labels.length, 2, record.id);
      assert.ok(loops.every((part) => part.material.transparent && part.material.opacity < 1));
      assert.ok(labels.every((part) => part.material.map));
      const [up, down] = loops.map((part) => part.getWorldPosition(new T.Vector3()));
      assert.ok(down.x > up.x && down.y < up.y, record.id);
      railCount++;
    }
    if (p.role.includes('lever')) {
      const actual = new T.Vector3(1, 0, 0).applyQuaternion(mesh.children.at(-1).quaternion).y;
      const expected = record === variants[1] ? 0.4 : -0.4;
      assert(Math.abs(actual - Math.sin(expected)) < 1e-8);
    }
    mesh.traverse((node) => {
      if (!node.isMesh) return;
      assert(node.geometry.attributes.uv);
      assert.equal(node.material.bumpMap.name, 'ABS grain');
    });
    const source = new T.Box3().setFromPoints(record.polys.flatMap((f) => f.v));
    const envelope = new T.Box3().setFromObject(mesh);
    for (const end of ['min', 'max']) assert(source[end].distanceTo(envelope[end]) < 1e-6, record.id);
    count++;
  }
}
assert.equal(count, 24);
assert.equal(railCount, 6);
assert.deepEqual(room.modelPorts, ports);
assert(room.staticRuns.every((r) => !r.groups.length));

const camera = new T.OrthographicCamera(-1, 1, 1, -1, 0.01, 200);
room.pan = [17, -12];
const {width, height} = canvas;
let projections = 0;
for (const [yaw, pitch] of [
  [0.24, 0.78],
  [-2, -0.62],
  [0, Math.PI / 2],
]) {
  const d = 1.5,
    scale = 1.75 * room.fit(width, height);
  syncCamera(camera, room, {scale, yaw, pitch, d});
  for (const {position} of room.modelPorts.values()) {
    const p = new T.Vector3(...position);
    const ndc = p.clone().project(camera);
    const [x, y, z] = p.sub(room.target).toArray();
    // Compare against the software room projection, including the top singularity.
    const X = Math.cos(yaw) * x - Math.sin(yaw) * z,
      Z = Math.sin(yaw) * x + Math.cos(yaw) * z;
    const Y = Math.cos(pitch) * y - Math.sin(pitch) * Z;
    assert(Math.abs((ndc.x * width) / 2 - X * scale - room.pan[0] * d) < 1e-7);
    assert(Math.abs((ndc.y * height) / 2 - Y * scale + room.pan[1] * d) < 1e-7);
    projections++;
  }
}
assert.equal(projections, 135);
console.log('Room shells matched 24 source envelopes and 135 projected ports. No added route solids.');
