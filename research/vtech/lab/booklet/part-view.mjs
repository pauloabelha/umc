import {stageWithTools} from './player.mjs';
// Read-only, SI units. All display modes use the solver's body transforms.
// The lattice samples triangle intersections, never the bounding volume.
import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
import {SoftwareRenderer} from '../software-renderer.mjs';
import {lightStudio, lightBounds, plastic, withUV} from './appearance/plastic.mjs';
import {bitSkin} from './appearance/bit.mjs';
import {returnSkin} from './appearance/return.mjs';
import {u} from './m08/assembly.mjs';

const vec = (a) => new T.Vector3(...a);
function surface(shape) {
  if (shape.kind === 'compound') {
    const meshes = shape.children.map((c) =>
      surface(c.shape)
        .applyQuaternion(new T.Quaternion(...c.rotation))
        .translate(...c.position),
    );
    const result = mergeGeometries(meshes);
    meshes.forEach((g) => g.dispose());
    return result;
  }
  if (shape.kind === 'box') return new T.BoxGeometry(...shape.size).toNonIndexed().deleteAttribute('uv');
  if (shape.kind !== 'trimesh') throw Error('Unsupported collider ' + shape.kind);
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(shape.vertices, 3));
  g.setIndex(Array.from(shape.indices));
  const flat = g.toNonIndexed();
  flat.computeVertexNormals();
  return flat;
}

export function cells(geom, pitch) {
  const keys = new Map(),
    p = geom.attributes.position,
    tri = new T.Triangle();
  const box = new T.Box3(),
    extent = new T.Box3();
  for (let i = 0; i < p.count; i += 3) {
    tri.a.fromBufferAttribute(p, i);
    tri.b.fromBufferAttribute(p, i + 1);
    tri.c.fromBufferAttribute(p, i + 2);
    extent.setFromPoints([tri.a, tri.b, tri.c]);
    const lo = extent.min.divideScalar(pitch).floor(),
      hi = extent.max.divideScalar(pitch).floor();
    for (let x = lo.x; x <= hi.x; x++)
      for (let y = lo.y; y <= hi.y; y++)
        for (let z = lo.z; z <= hi.z; z++) {
          const key = x + ',' + y + ',' + z;
          if (keys.has(key)) continue;
          box.min.set(x, y, z).multiplyScalar(pitch);
          box.max.copy(box.min).addScalar(pitch);
          if (box.intersectsTriangle(tri)) keys.set(key, box.getCenter(new T.Vector3()));
        }
  }
  return [...keys.values()];
}
// One transform per body. Only its visible child changes on a view switch.
export function buildDisplay(exp, loop = false) {
  const world = new T.Group();
  const bodies = new Map(),
    byId = new Map(exp.parts.map((p) => [p.id, p]));
  for (const b of exp.bodies) {
    const group = new T.Group(),
      mesh = new T.Mesh(
        surface(b.shape),
        new T.MeshStandardMaterial({
          color: b.id.endsWith('/rotor') ? '#5046a4' : b.color,
          side: T.DoubleSide,
          roughness: 0.64,
          metalness: 0.04,
          transparent: b.id.includes('/cheek'),
          opacity: b.id.includes('/cheek') ? 0.23 : 1,
          depthWrite: !b.id.includes('/cheek'),
        }),
      );
    group.name = b.id;
    group.userData.owner = b.owner;
    group.position.fromArray(b.position);
    group.quaternion.fromArray(b.rotation);
    const part = byId.get(b.owner);
    const skin =
      (b.id.endsWith('/rim') ? null : bitSkin(part, b, exp.entry)) ?? returnSkin(part, b, mesh.geometry);
    if (!skin) throw Error('No part view for ' + part.kind);
    mesh.name = 'colliders';
    skin.name = 'parts';
    skin.traverse((o) => {
      if (!o.isMesh) return;
      o.geometry = withUV(o.geometry, u);
      o.castShadow = o.receiveShadow = true;
    });
    group.add(mesh, skin);
    world.add(group);
    bodies.set(b.id, group);
  }

  function show(mode, inside = false) {
    let count = 0;
    for (const group of bodies.values()) {
      const [part] = group.children;
      const enclosed = group.name.includes('/cheek') || group.name.endsWith('/bowl');
      group.visible = !(inside && enclosed);
      if (mode === 'cubes' && group.children.length === 2) {
        const unit = byId.get(group.userData.owner).kind === 'Support cube';
        const pitch = unit ? 0.06 : loop ? 0.009 : 0.005,
          samples = unit ? [new T.Vector3()] : cells(part.geometry, pitch);
        const cubes = new T.InstancedMesh(
          new T.BoxGeometry(...Array(3).fill(0.92 * pitch)),
          new T.MeshStandardMaterial({color: part.material.color}),
          samples.length,
        );
        samples.forEach((point, i) => cubes.setMatrixAt(i, new T.Matrix4().makeTranslation(point)));
        cubes.name = 'cubes';
        group.add(cubes);
      }
      for (const child of group.children) {
        child.visible = child.name === mode;
        if (child.visible && child.isInstancedMesh) count += child.count;
      }
    }
    return count;
  }
  show('parts');
  return {world, bodies, byId, show};
}

export function partView(host, exp, {loop = false} = {}) {
  const stage = document.createElement('div'),
    bar = document.createElement('div'),
    info = document.createElement('span');
  stage.className = 'bit-stage m08-stage';
  bar.className = 'viewbar part-bar';
  info.className = 'caption';
  const frame = stageWithTools(stage, bar);
  host.append(frame, info);
  let renderer;
  try {
    renderer = new T.WebGLRenderer({antialias: true, preserveDrawingBuffer: true});
  } catch {
    renderer = new SoftwareRenderer();
  }
  const canvas = renderer.domElement;
  renderer.setPixelRatio(Math.min(Math.max(devicePixelRatio, 1.25), 1.8));
  stage.append(canvas);
  canvas.setAttribute('aria-label', 'Orbitable assembly · select any component to focus');
  const scene = new T.Scene(),
    camera = new T.OrthographicCamera(-1, 1, 1, -1, 0.001, 20);
  scene.background = new T.Color(0xf6f5ee);
  const key = lightStudio(scene, renderer);
  const {world, bodies, byId, show} = buildDisplay(exp, loop);
  scene.add(world);
  const box = new T.Box3().setFromObject(world, true);
  box.expandByPoint(vec(exp.entry).add(new T.Vector3(0, 0.014, 0)));
  const center = box.getCenter(new T.Vector3());
  const radius = box.getSize(new T.Vector3()).length() * 0.53;
  lightBounds(scene, renderer, key, center, radius);
  const ball = new T.Mesh(
    new T.SphereGeometry(exp.radius ?? 0.0108, 32, 20),
    plastic(exp.material === 'C' ? 0xde5728 : 0x029bb4, {roughness: 0.18, clearcoat: 0.65}),
  );
  ball.castShadow = true;
  const halo = new T.Mesh(
    new T.RingGeometry(0.0145, 0.017, 48),
    new T.MeshBasicMaterial({
      color: 0xef5828,
      side: T.DoubleSide,
      transparent: true,
      opacity: 0.82,
      depthTest: false,
      depthWrite: false,
    }),
  );
  halo.renderOrder = 5;
  scene.add(ball, halo);
  const orbit = new OrbitControls(camera, canvas);
  orbit.minZoom = 0.45;
  orbit.maxZoom = 10;
  orbit.enableDamping = false;
  let follow = false,
    mode = 'parts',
    inside = false,
    top = false,
    disposed = false,
    scheduled;
  function draw() {
    if (!disposed && !scheduled)
      scheduled = requestAnimationFrame(() => {
        scheduled = null;
        if (disposed) return;
        halo.quaternion.copy(camera.quaternion);
        halo.scale.setScalar(
          Math.max(1, (10 * (camera.top - camera.bottom)) / stage.clientHeight / camera.zoom / 0.017),
        );
        renderer.render(scene, camera);
      });
  }
  function button(title, fn) {
    const b = document.createElement('button');
    b.textContent = title;
    b.onclick = fn;
    bar.append(b);
    return b;
  }
  function track(point) {
    camera.position.add(point.clone().sub(orbit.target));
    orbit.target.copy(point);
    orbit.update();
    draw();
  }
  // Frame the projected surfaces rather than the empty corners of the
  // assembly's bounding box. Preserve the user's zoom while running.
  let framed = true;
  function fit() {
    framed = true;
    orbit.target.copy(center);
    camera.position
      .copy(center)
      .add(
        (top
          ? vec([0, 1, 0.0001])
          : exp.supports
            ? vec([-1.25, 1.05, -0.86])
            : loop
              ? vec([0.77, 0.91, -1.05])
              : vec([0.72, 0.85, 1.47])
        )
          .normalize()
          .multiplyScalar(2.6),
      );
    camera.lookAt(center);
    const inverse = new T.Matrix4().makeRotationFromQuaternion(camera.quaternion.clone().invert());
    const matrix = new T.Matrix4(),
      extent = new T.Box3(),
      v = new T.Vector3();
    world.updateMatrixWorld(true);
    for (const group of bodies.values()) {
      group.getObjectByName('parts').traverse((o) => {
        if (!o.isMesh) return;
        matrix.multiplyMatrices(inverse, o.matrixWorld);
        const p = o.geometry.getAttribute('position');
        for (let i = 0; i < p.count; i++)
          extent.expandByPoint(v.fromBufferAttribute(p, i).applyMatrix4(matrix));
      });
    }
    extent.expandByPoint(vec(exp.entry).applyMatrix4(inverse));
    const size = extent.getSize(v);
    camera.zoom =
      0.84 * Math.min((camera.right - camera.left) / size.x, (camera.top - camera.bottom) / size.y);
    const target = extent.getCenter(new T.Vector3()).applyQuaternion(camera.quaternion);
    camera.position.add(target.clone().sub(center));
    orbit.target.copy(target);
    camera.updateProjectionMatrix();
    orbit.update();
    draw();
  }
  function resize() {
    const w = stage.clientWidth,
      h = stage.clientHeight;
    if (!w || !h) return;
    renderer.setSize(w, h, false);
    const half = radius * Math.max(1, h / w);
    camera.top = half;
    camera.bottom = -half;
    camera.left = (-half * w) / h;
    camera.right = (half * w) / h;
    if (framed && !follow) return fit();
    camera.updateProjectionMatrix();
    draw();
  }
  function setFollow(value) {
    follow = value;
    followButton.setAttribute('aria-pressed', String(value));
    if (follow && ball.visible) track(ball.position);
  }
  function projection(value) {
    top = value;
    orbit.enableRotate = !top;
    overhead.setAttribute('aria-pressed', String(top));
    orbit3d.setAttribute('aria-pressed', String(!top));
    setFollow(false);
    fit();
  }
  const orbit3d = button('3D', () => projection(false)),
    overhead = button('2D', () => projection(true));
  const insideButton = button('Inside', () => {
    inside = !inside;
    display('parts');
  });
  insideButton.hidden = !exp.parts.some((p) => p.kind === 'M-08 Bit');
  const colliders = button('Colliders', () => display(mode === 'colliders' ? 'parts' : 'colliders'));
  const lattice = button('Cubes', () => display(mode === 'cubes' ? 'parts' : 'cubes'));
  function display(next) {
    mode = next;
    if (mode !== 'parts') inside = false;
    canvas.dataset.appearance = inside ? 'inside' : mode;
    canvas.dataset.cells = show(mode, inside);
    insideButton.setAttribute('aria-pressed', String(inside));
    lattice.setAttribute('aria-pressed', String(mode === 'cubes'));
    colliders.setAttribute('aria-pressed', String(mode === 'colliders'));
    draw();
  }
  display('parts');
  // Canvas fallback does not implement instancing.
  if (renderer.isSoftware) lattice.hidden = true;
  const followButton = button('Follow marble', () => setFollow(!follow));
  button('Fit', () => {
    setFollow(false);
    fit();
    info.textContent = '';
    delete canvas.dataset.focus;
  });
  const owners = [...byId.keys()];
  canvas.dataset.owners = owners.join(' ');
  let start;
  canvas.addEventListener('pointerdown', (e) => {
    start = [e.clientX, e.clientY];
  });
  canvas.addEventListener('pointerup', (e) => {
    if (!start || Math.hypot(e.clientX - start[0], e.clientY - start[1]) > 5) return;
    const r = canvas.getBoundingClientRect(),
      ray = new T.Raycaster();
    ray.setFromCamera(
      new T.Vector2((2 * (e.clientX - r.left)) / r.width - 1, 1 - (2 * (e.clientY - r.top)) / r.height),
      camera,
    );
    // Three's recursive raycast also visits hidden meshes. Restrict it
    // to the current skin, including the meshes inside nested housings.
    const visible = [];
    world.traverseVisible((o) => {
      if (o.isMesh) visible.push(o);
    });
    const [hit] = ray.intersectObjects(visible, false);
    if (!hit) return;
    let group = hit.object;
    while (group.parent !== world) group = group.parent;
    const owner = group.userData.owner,
      part = byId.get(owner);
    setFollow(false);
    camera.zoom = Math.max(camera.zoom, loop ? 2.65 : 1.94);
    camera.updateProjectionMatrix();
    track(hit.point);
    info.textContent = owner + ' · ' + part.kind + ' · ' + Object.keys(part.ports).join(' / ');
    canvas.dataset.focus = owner;
  });
  orbit.addEventListener('start', () => {
    framed = false;
    setFollow(false);
  });
  orbit.addEventListener('change', draw);
  const observer = new ResizeObserver(resize);
  observer.observe(stage);
  resize();
  projection(false);
  return {
    update({position, mechanisms = []}) {
      for (const body of mechanisms) {
        const obj = bodies.get(body.id);
        if (!obj) throw Error('Unknown moving body ' + body.id);
        if (body.position) obj.position.fromArray(body.position);
        obj.quaternion.fromArray(body.rotation);
      }
      ball.visible = halo.visible = !!position;
      if (position) {
        ball.position.fromArray(position);
        halo.position.copy(ball.position);
        if (follow) track(ball.position);
      }
      draw();
    },
    dispose() {
      disposed = true;
      cancelAnimationFrame(scheduled);
      observer.disconnect();
      orbit.dispose();
      scene.traverse((o) => {
        o.geometry?.dispose();
        o.material?.dispose();
        if (o.isInstancedMesh) o.dispose();
      });
      renderer.dispose?.();
      frame.remove();
      info.remove();
    },
  };
}
