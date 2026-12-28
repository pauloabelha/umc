// Read-only, SI units. Both display modes use the solver's body transforms.
// The lattice samples triangle intersections, never the bounding volume.
import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
import {SoftwareRenderer} from '../software-renderer.mjs';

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
export function partView(host, exp, {loop = false} = {}) {
  const stage = document.createElement('div'),
    bar = document.createElement('div'),
    info = document.createElement('span');
  stage.className = 'bit-stage m08-stage';
  bar.className = 'viewbar part-bar';
  info.className = 'caption';
  host.append(stage, bar, info);
  let renderer;
  try {
    renderer = new T.WebGLRenderer({antialias: true, preserveDrawingBuffer: true});
  } catch {
    renderer = new SoftwareRenderer();
  }
  const canvas = renderer.domElement;
  renderer.setPixelRatio(Math.min(devicePixelRatio, 1.6));
  stage.append(canvas);
  canvas.setAttribute('aria-label', 'Orbitable assembly · select any component to focus');
  const scene = new T.Scene(),
    world = new T.Group(),
    camera = new T.OrthographicCamera(-1, 1, 1, -1, 0.001, 20);
  scene.background = new T.Color(0xf6f5ee);
  const key = new T.DirectionalLight(0xfff7e3, 2.05);
  key.position.set(1.1, 2.5, 1.4);
  scene.add(world, key, new T.HemisphereLight(0xffffff, 0xcebea4, 2.12));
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
    group.add(mesh);
    world.add(group);
    bodies.set(b.id, group);
  }
  const box = new T.Box3().setFromObject(world, true),
    center = box.getCenter(new T.Vector3());
  const radius = box.getSize(new T.Vector3()).length() * 0.53;
  const ball = new T.Mesh(
    new T.SphereGeometry(0.0108, 32, 20),
    new T.MeshStandardMaterial({color: 0x0493a8, roughness: 0.24}),
  );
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
    blocks = false,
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
  function fit() {
    orbit.target.copy(center);
    camera.position
      .copy(center)
      .add(
        (top ? vec([0, 1, 0.0001]) : loop ? vec([0.77, 0.91, -1.05]) : vec([0.54, 0.68, 1.28]))
          .normalize()
          .multiplyScalar(2.6),
      );
    camera.zoom = loop ? 1.14 : 1;
    camera.lookAt(center);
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
  if (!loop) {
    const inside = button('Inside', () => {
      const on = inside.getAttribute('aria-pressed') !== 'true';
      inside.setAttribute('aria-pressed', String(on));
      for (const [id, g] of bodies) if (id.includes('/cheek') || id.endsWith('/bowl')) g.visible = !on;
      draw();
    });
  }
  const lattice = button('Cubes', () => {
    blocks = !blocks;
    lattice.setAttribute('aria-pressed', String(blocks));
    let count = 0;
    for (const group of bodies.values()) {
      const [part] = group.children;
      if (blocks && group.children.length === 1) {
        const pitch = loop ? 0.009 : 0.005,
          samples = cells(part.geometry, pitch);
        const cubes = new T.InstancedMesh(
          new T.BoxGeometry(...Array(3).fill(0.92 * pitch)),
          part.material,
          samples.length,
        );
        samples.forEach((point, i) => cubes.setMatrixAt(i, new T.Matrix4().makeTranslation(point)));
        group.add(cubes);
      }
      const cubes = group.children[1];
      part.visible = !blocks;
      if (cubes) {
        cubes.visible = blocks;
        count += cubes.count;
      }
    }
    canvas.dataset.cells = count;
    draw();
  });
  // Canvas fallback does not implement instancing.
  if (renderer.isSoftware) lattice.hidden = true;
  const followButton = button('Follow marble', () => setFollow(!follow));
  button('Fit', () => {
    setFollow(false);
    fit();
    info.textContent = '';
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
    const hit = ray.intersectObject(world).find((x) => x.object.visible);
    if (!hit) return;
    const owner = hit.object.parent.userData.owner,
      part = byId.get(owner);
    setFollow(false);
    camera.zoom = loop ? 2.4 : 1.65;
    camera.updateProjectionMatrix();
    track(hit.point);
    info.textContent = owner + ' · ' + part.kind + ' · ' + Object.keys(part.ports).join(' / ');
    canvas.dataset.focus = owner;
  });
  orbit.addEventListener('start', () => setFollow(false));
  orbit.addEventListener('change', draw);
  const observer = new ResizeObserver(resize);
  observer.observe(stage);
  projection(false);
  resize();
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
      stage.remove();
      bar.remove();
      info.remove();
    },
  };
}
