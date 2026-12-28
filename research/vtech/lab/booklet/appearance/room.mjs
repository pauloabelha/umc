// Visual pass for the compact, conditional room. Routes, labels, hit testing
// and voxelization remain on the original RoomAssembly3D projection.
import * as T from 'three';
import {RoundedBoxGeometry} from 'three/addons/geometries/RoundedBoxGeometry.js';
import {RoomAssembly3D, roomScoopProfile} from '../../crystal-room-3d.mjs';
import {colors} from '../../catalog.mjs';
import {partSkin} from '../mechanisms/skins.mjs';
import {plastic, lightStudio} from './plastic.mjs';

// Each boxPolys block has six ordered faces. Opposite Z faces give the
// original oriented extents in the current pose, including compact translation.
function block(polys, i) {
  const [a, b, , d] = polys[i].v,
    [e, , g] = polys[i + 1].v;
  const axes = [d, b, e].map((point) => point.clone().sub(a));
  const size = axes.map((axis) => axis.length());
  const frame = new T.Matrix4().makeBasis(...axes.map((axis) => axis.normalize()));
  const rotation = new T.Quaternion().setFromRotationMatrix(frame);
  return {size, rotation, center: a.clone().lerp(g, 0.5)};
}

// The logical room uses shorter M-18 and M-56 models than the isolated
// physical experiments. Fit their visual trim within the source envelope.
function fitTrim(node, faces) {
  const target = new T.Box3().setFromPoints(faces.flatMap((p) => p.v));
  const source = new T.Box3().setFromObject(node);
  node.scale.copy(target.getSize(new T.Vector3())).divide(source.getSize(new T.Vector3()));
  node.position
    .copy(target.getCenter(new T.Vector3()))
    .sub(source.getCenter(new T.Vector3()).multiply(node.scale));
  return node;
}

// The compact schematic keeps its own pitch and spans. Use its five
// sortProfile solids for the same rail skin. Seat the two hanging buckles
// at the underside at each end before fitting the schematic envelope.
function sorterTrim(polys) {
  const strip = block(polys, 0);
  const profile = [
    'M-56/contact strip',
    'M-56/mold rib',
    'M-56/mold rib',
    'M-56 near mounting clip',
    'M-56 far mounting clip',
  ].map((id, i) => {
    const {size, center, rotation} = block(polys, 6 * i);
    const p = center.sub(strip.center).toArray();
    if (i >= 3) {
      const end = new T.Vector3((Math.sign(p[0]) * strip.size[0]) / 2, -strip.size[1] / 2, 0);
      p[1] = end.applyQuaternion(strip.rotation).y;
    }
    return {id, kind: 'box', size, p, rot: new T.Euler().setFromQuaternion(rotation).z};
  });
  return fitTrim(partSkin('M-56', null, profile), polys);
}

export function skinRecord({id, polys}, piece) {
  const group = new T.Group();
  group.name = id;
  const materials = new Map();
  function paint(color, glass = false) {
    if (!materials.has(color))
      materials.set(
        color,
        plastic(color, glass ? {opacity: 0.36, transparent: true, depthWrite: false} : {}),
      );
    return materials.get(color);
  }
  let first = 0;
  if (piece.stock === 'M-18') {
    // Each interval of barProfile comprises a floor and two rim sections.
    // The existing pivot base is the last, separate box.
    first = (roomScoopProfile.length - 1) * 3 * 6;
    group.add(fitTrim(partSkin('M-18', null, roomScoopProfile), polys.slice(0, first)));
  }
  if (piece.stock === 'M-56') {
    first = 5 * 6;
    group.add(sorterTrim(polys.slice(0, first)));
  }
  for (let i = first; i < polys.length; i += 6) {
    const {size, center, rotation} = block(polys, i);
    const {color, tag} = polys[i];
    const glass = tag?.endsWith('-cheek');
    // The room's unnumbered T gate and custom level merger retain their
    // own models. A translucent cheek exposes the actual retained rocker.
    const finish = glass
      ? colors.yellow
      : tag?.endsWith('/rocker')
        ? colors.green
        : tag?.startsWith('lever/')
          ? colors.blue
          : piece.stock === 'M-56' && i >= 5 * 6
            ? colors.gray
            : color;
    const geo = new RoundedBoxGeometry(...size, 1, Math.min(0.035, Math.min(...size) / 3));
    const mesh = new T.Mesh(geo, paint(finish, glass));
    mesh.position.copy(center);
    mesh.quaternion.copy(rotation);
    group.add(mesh);
  }
  return group;
}

// Match the exact orthographic project() used for all existing overlay
// coordinates, including pan, high-DPI canvases, and the overhead view.
export function syncCamera(camera, room, {scale, yaw, pitch, d}) {
  const {width, height} = room.canvas;
  const [dx, dy] = room.pan.map((x) => x * d);
  const sn = Math.sin(yaw),
    cs = Math.cos(yaw),
    sp = Math.sin(pitch),
    cp = Math.cos(pitch);
  camera.position
    .set(sn * cp, sp, cs * cp)
    .multiplyScalar(100)
    .add(room.target);
  camera.up.set(-sn * sp, cp, -cs * sp);
  camera.lookAt(room.target);
  Object.assign(camera, {
    left: (-width / 2 - dx) / scale,
    right: (width / 2 - dx) / scale,
    top: (height / 2 + dy) / scale,
    bottom: (-height / 2 + dy) / scale,
  });
  camera.updateProjectionMatrix();
  camera.updateMatrixWorld();
}

const home = {yaw: 0.24, pitch: 0.78};
export class BookletRoom extends RoomAssembly3D {
  reset() {
    super.reset(home);
  }
  constructor(canvas, info, options) {
    super(canvas, info, options);
    Object.assign(this, home);
    this.scene = new T.Scene();
    this.camera = new T.OrthographicCamera(-1, 1, 1, -1, 0.01, 200);
    this.parts = new Map();
    this.pieces = new Map(this.staticPieces.map(({p}) => ['piece/' + p.id, p]));
    try {
      this.renderer = new T.WebGLRenderer({alpha: true, antialias: true, preserveDrawingBuffer: true});
      lightStudio(this.scene, this.renderer);
      this.renderer.domElement.addEventListener('webglcontextlost', () => {
        this.lost = true;
        this.draw();
      });
      this.renderer.domElement.addEventListener('webglcontextrestored', () => {
        this.lost = false;
        this.key = null;
        this.draw();
      });
    } catch {
      // A software-only browser can still inspect the actual solid envelopes.
      this.renderer = null;
    }
  }
  draw() {
    super.draw();
    if (!this.data) return;
    const mode = !this.data.sprite
      ? 'voxels'
      : this.raw || this.lost || !this.renderer
        ? 'geometry'
        : 'parts';
    this.canvas.dataset.appearance = mode;
    const {bit, cPhase, hPhase} = this.data.state;
    const selected = this.selectedOwner ? this.selectedOwner.slice('piece/'.length) + ' · ' : '';
    const model =
      mode === 'voxels'
        ? this.canvas.dataset.voxelCount + ' cells'
        : mode === 'geometry'
          ? 'Source solids'
          : 'Illustrative shells';
    this.info.textContent =
      selected +
      model +
      ' · pose ' +
      (1 - bit) +
      ' · phase C ' +
      cPhase +
      ' / H ' +
      hPhase +
      '. Stock fit remains open.';
  }
  paintParts(ctx, records, view) {
    const {renderer, scene, camera, parts} = this;
    // Avoid overlap with the gesture instructions on small screens.
    // The separate marble label coordinates are the actual projected ports.
    for (const label of view.labels) {
      const piece = this.pieces.get('piece/' + label.text);
      if (!this.focused && piece.role.startsWith('boundary')) {
        label.p = label.marble.slice();
        if (this.topMode && piece.role === 'boundary inlet')
          label.p[0] += Math.sign(piece.anchor[0]) * 22 * view.d;
      } else if (!this.focused && this.topMode) {
        // In plan view, height projects to zero. Keep names clear of the
        // channel mouths and marble markers on the compact map.
        if (piece.role === 'merge') {
          const side = piece.anchor[0] < 0 ? -1 : 1;
          label.p[0] += side * (22 * view.d + view.scale * 1.15);
          label.p[1] += 7 * view.d;
        } else label.p[1] -= 14 * view.d;
      }
      if (label.p[1] >= 0 && label.p[1] < 52 * view.d) {
        if (this.focused) label.p[1] = -1;
        else label.p[1] = 52 * view.d;
      }
    }
    if (this.raw || this.lost || !renderer) return false;
    const {width, height} = this.canvas;
    const key = [
      width,
      height,
      view.scale,
      view.pitch,
      view.yaw,
      view.d,
      ...this.pan,
      ...this.target.toArray(),
      this.selectedOwner,
    ].join('/');
    if (key !== this.key || records.some((r, i) => r !== this.previous[i])) {
      this.key = key;
      this.previous = records;
      for (const node of parts.values()) node.visible = false;
      for (const record of records) {
        if (!parts.has(record)) {
          const node = skinRecord(record, this.pieces.get(record.id));
          parts.set(record, node);
          scene.add(node);
        }
        const node = parts.get(record);
        node.visible = true;
        node.traverse((o) => {
          if (o.isMesh)
            o.material.emissive.set(node.name === this.selectedOwner ? '#492100' : '#000000');
        });
      }
      if (renderer.domElement.width !== width || renderer.domElement.height !== height)
        renderer.setSize(width, height, false);
      syncCamera(camera, this, view);
      renderer.render(scene, camera);
    }
    ctx.drawImage(renderer.domElement, 0, 0);
    return true;
  }
}
