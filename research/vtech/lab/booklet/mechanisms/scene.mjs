import {cameraTools} from '../camera-tools.mjs';
import {observedPaths} from './observed-paths.mjs';
import {roomSections} from '../room-sections.mjs';
import * as T from 'three';
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
import {buildDisplay, cells as occupiedCells} from '../part-view.mjs';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {partSkin, trayPivot} from './skins.mjs';
import {plastic, lightStudio, lightBounds} from '../appearance/plastic.mjs';
import {SoftwareRenderer} from '../../software-renderer.mjs';

const vec = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z);
const paint = (color) => new T.MeshStandardMaterial({color, roughness: 0.54, side: T.DoubleSide});
function center(node) {
  node.updateWorldMatrix(true, false);
  return new T.Box3().setFromObject(node).getCenter(vec());
}
function collectMaterials(node, materials = new Set()) {
  node.traverse((mesh) => {
    if (mesh.material?.emissive) materials.add(mesh.material);
  });
  return materials;
}

function collider(shape) {
  let geom;
  if (shape.size) geom = new T.BoxGeometry(...shape.size);
  else {
    geom = new T.BufferGeometry();
    geom.setAttribute('position', new T.Float32BufferAttribute(shape.vertices, 3));
    geom.setIndex(shape.indices);
    geom.computeVertexNormals();
  }
  const mesh = new T.Mesh(geom, paint(shape.color));
  mesh.position.set(...shape.position);
  if (shape.rotation) mesh.quaternion.set(...shape.rotation);
  else mesh.rotation.set(0, shape.yaw ?? 0, shape.roll, 'YXZ');
  return mesh;
}

// Mark only cells intersected by a real collider face, in the owner's local
// frame. The tray carries its sampled shell through the same hinge transform.
function shell(node, software) {
  const pitch = 0.18,
    material = node.children[0].material;
  const surfaces = node.children.map((mesh) => {
    mesh.updateMatrix();
    return mesh.geometry.toNonIndexed().applyMatrix4(mesh.matrix);
  });
  const merged = mergeGeometries(surfaces);
  const cells = occupiedCells(merged, pitch);
  merged.dispose();
  surfaces.forEach((g) => g.dispose());
  const cube = new T.BoxGeometry(...Array(3).fill(0.91 * pitch));
  if (software) {
    const group = new T.Group();
    for (const p of cells) {
      const mesh = new T.Mesh(cube, material);
      mesh.position.copy(p);
      group.add(mesh);
    }
    return group;
  }
  const batch = new T.InstancedMesh(cube, material, cells.length);
  cells.forEach((p, i) => batch.setMatrixAt(i, new T.Matrix4().makeTranslation(p)));
  return batch;
}

// The M-08 already owns its rocker, rails and bowl in SI units. Nest
// that display intact, scaling only its parent into this view's 40 mm cells.
function rockerDisplay(id, {bodies, origin, entry}) {
  const bowl = bodies.find((body) => body.id.endsWith('/bowl'));
  const localEntry = entry.map((v, i) => v - origin[i]);
  const neck = bowl ? [0, bowl.shape.vertices[1], 0] : localEntry;
  const display = buildDisplay({
    parts: [
      {id, kind: 'M-08 Bit', ports: {in: neck}},
      ...(bowl ? [{id: id + '-bowl', kind: 'M-08 funnel'}] : []),
    ],
    entry: localEntry,
    bodies: bodies.map((body) => ({...body, owner: body.id.split('/')[0]})),
  });
  const arm = display.bodies.get(id + '/rocker');
  display.world.scale.setScalar(1 / 0.04);
  display.world.position.fromArray(origin).divideScalar(0.04);
  return {
    world: display.world,
    show: display.show,
    pose(q) {
      arm.quaternion.fromArray(q.rotation);
      if (q.position)
        arm.position
          .fromArray(q.position)
          .multiplyScalar(0.04)
          .sub(vec(...origin));
    },
  };
}

export function createScene(stage, board, rig, onFocus) {
  let renderer;
  try {
    renderer = new T.WebGLRenderer({antialias: true, preserveDrawingBuffer: true});
  } catch {
    renderer = new SoftwareRenderer();
  }
  renderer.setPixelRatio(Math.min(devicePixelRatio, 1.5));
  const canvas = renderer.domElement;
  canvas.setAttribute(
    'aria-label',
    'Live ' + board.id + ' model. Drag to orbit, tap a component to focus.',
  );
  stage.append(canvas);
  const scene = new T.Scene(),
    camera = new T.OrthographicCamera(-1, 1, 1, -1, 0.01, 100);
  scene.background = new T.Color('#f5f4ee');
  const key = lightStudio(scene, renderer);
  const orbit = new OrbitControls(camera, canvas);
  orbit.minZoom = 0.6;
  orbit.maxZoom = rig.returnExp ? 32 : 6;
  const model = new T.Group();
  scene.add(model);
  const leaves = board.children.map(({id, kind, localId = id}) => {
    // Socket frames are fixed. Motion belongs only to a shaft or tray.
    const frame = new T.Group(),
      node = new T.Group();
    const transform = rig.transforms?.[id];
    if (transform?.position) frame.position.fromArray(transform.position);
    if (transform?.rotation) frame.quaternion.fromArray(transform.rotation);
    model.add(frame);
    if (kind === 'M-08') {
      const bit = rockerDisplay(localId, rig.display[id]);
      frame.add(bit.world);
      return {
        id,
        kind,
        frame,
        actual: bit.world,
        parts: bit.world,
        bit,
        materials: collectMaterials(bit.world),
      };
    }
    const actual = new T.Group();
    const shapes = rig.geometry.filter((s) => s.id === id);
    for (const s of shapes) actual.add(collider(s));
    const parts = partSkin(kind, actual, rig.display?.[id]);
    const pivot = kind === 'M-18' ? trayPivot() : null;
    if (pivot) frame.add(pivot);
    frame.add(node);
    node.add(actual, parts);
    actual.visible = false;
    const materials = new Set();
    for (const group of [parts, actual, pivot])
      group?.traverse((mesh) => {
        if (!mesh.isMesh) return;
        if (group !== actual) mesh.castShadow = mesh.receiveShadow = true;
        materials.add(mesh.material);
      });
    return {
      id,
      kind,
      frame,
      node,
      actual,
      parts,
      pivot,
      materials,
      moving: shapes.some((s) => s.moving),
    };
  });
  // The connected lift trains are the same Loop parts and SI poses.
  // Their parent is the only conversion to this scene's 40 mm cells.
  const tracks = rig.returnExp && buildDisplay(rig.returnExp, true);
  const returns = new Map();
  const scope = tracks ? (rig.scope ?? roomSections(board, rig.routes)) : null;
  let section = 'all';
  if (tracks) {
    tracks.world.scale.setScalar(1 / 0.04);
    model.add(tracks.world);
    for (const body of tracks.bodies.values()) {
      const id = body.userData.owner;
      if (!returns.has(id))
        returns.set(id, {...tracks.byId.get(id), actual: body, frames: [], materials: new Set()});
      returns.get(id).frames.push(body);
      collectMaterials(body, returns.get(id).materials);
    }
  }
  const byId = new Map([...leaves.map((l) => [l.id, l]), ...returns]);
  // Cache world bounds of installed parts, only for the camera. The actual
  // observations still come exclusively from the simulator's exit planes.
  const boxes = new Map();
  if (scope) {
    model.updateMatrixWorld(true);
    for (const [id, leaf] of byId) {
      const box = new T.Box3();
      for (const part of leaf.frames ?? [leaf.frame]) box.expandByObject(part);
      boxes.set(id, box);
    }
    if (scope.index.size !== byId.size) throw Error('Missing room display parts');
  }
  function visible(id) {
    return (
      section === 'all' ||
      (section === 'core'
        ? (scope.core?.has(id) ?? !scope.byName.get(scope.index.get(id)).material)
        : scope.index.get(id) === section)
    );
  }
  function applySection(name) {
    if (name !== 'all' && name !== 'core' && !scope.byName.has(name))
      throw Error('Unknown section ' + name);
    section = name;
    for (const [id, leaf] of byId)
      for (const frame of leaf.frames ?? [leaf.frame]) frame.visible = visible(id);
    canvas.dataset.framing = section === 'all' ? 'all' : 'core';
    canvas.dataset.section = section;
    canvas.dataset.shown = [...byId.keys()].filter(visible).join(' ');
  }
  if (scope) applySection(section);
  let highlighted = [];
  canvas.dataset.owners = [...byId.keys()].join(' ');
  canvas.dataset.appearance = 'parts';
  canvas.dataset.cells = 0;
  const paths = board.id === 'X' ? observedPaths(stage) : null;
  // A board can have several helpers of one material. Keep selection
  // attached to the particular helper while it travels between leaves.
  const slots = rig.slots ?? ['B', 'C'].map((material) => ({key: material, material}));
  const balls = slots.map(({key, material}) => {
    const color = material === 'C' ? '#ec5728' : '#00a7c6';
    const mesh = new T.Mesh(
      new T.SphereGeometry(rig.radius, 32, 24),
      plastic(color, {
        clearcoat: 0.78,
        roughness: 0.18,
        metalness: material === 'C' ? 0.18 : 0,
        bumpMap: null,
      }),
    );
    mesh.castShadow = true;
    mesh.visible = false;
    scene.add(mesh);
    const halo = document.createElement('span');
    halo.className = 'mechanism-halo';
    halo.style.color = color;
    stage.append(halo);
    return {key, material, mesh, halo};
  });
  let width = 0,
    height = 0,
    flat = false,
    follow = false,
    focus = null;
  function draw() {
    if (!width || !height) return;
    if (scope)
      for (const ball of balls)
        ball.mesh.visible = ball.present && (!ball.where || visible(ball.where.id));
    if (renderer.isSoftware) renderer.lastRender = 0;
    if (+canvas.dataset.zoom !== camera.zoom) canvas.dataset.zoom = camera.zoom;
    renderer.render(scene, camera);
    paths?.project(camera, width, height);
    for (const {mesh, halo} of balls) {
      halo.hidden = !mesh.visible;
      if (!mesh.visible) continue;
      const p = mesh.position.clone().project(camera);
      const d = (2 * rig.radius * width * camera.zoom) / (camera.right - camera.left) + 12;
      Object.assign(halo.style, {
        width: d + 'px',
        height: d + 'px',
        left: ((p.x + 1) * width) / 2 + 'px',
        top: ((1 - p.y) * height) / 2 + 'px',
      });
    }
  }
  const bounds = new T.Box3().setFromObject(model),
    home = bounds.getCenter(vec());
  const diameter = bounds.getSize(vec()).length();
  const cameraDistance = Math.max(18, diameter * 1.2);
  camera.far = Math.max(100, 3 * cameraDistance);
  lightBounds(scene, renderer, key, home, diameter * 0.53);
  function direction() {
    if (tracks) {
      const aspect = width / height > 1.4 ? 'landscape' : 'portrait';
      if (flat && scope.flat) return vec(...scope.flat[aspect]);
      if (flat)
        return section === 'all' || scope.byName.get(section)?.material ? vec(1, 0, 0) : vec(0, 0, 1);
      if (section === 'all' && scope.overview) return vec(...scope.overview[aspect]);
      // On a narrow stage separate the return runs along the diagonal.
      if (section === 'all') return vec(5, 6, -Math.min(9, (10 * height) / width));
      if (section === 'core') return vec(8, 3, 12);
      return vec(...(scope.byName.get(section)?.direction ?? [8, 10, 5]));
    }
    if (flat) return board.id === 'merge0' ? vec(0, 1, 0.0001) : vec(0, 0, 1);
    if (board.id === 'merge0') return vec(3, 13, 7);
    if (board.id === 'X') return vec(6, 7, 11);
    if (board.id === 'B') return vec(4.5, 6, 13);
    return vec(5, 6, 12);
  }
  function fit() {
    if (!width || !height) return;
    camera.position.copy(home).addScaledVector(direction().normalize(), cameraDistance);
    camera.lookAt(home);
    camera.zoom = 1;
    orbit.target.copy(home);
    camera.updateMatrixWorld();
    // Fit actual visible surfaces, not all eight corners of the bounding
    // volume. The empty corners dominate when viewing the ramps diagonally.
    const projected = new T.Box3(),
      vertex = vec(),
      toCamera = new T.Matrix4();
    const groups = leaves.filter((l) => visible(l.id)).flatMap(({parts, pivot}) => [parts, pivot]);
    if (tracks)
      for (const body of tracks.bodies.values())
        if (body.visible) groups.push(body.getObjectByName('parts'));
    model.updateMatrixWorld(true);
    for (const group of groups)
      group?.traverse((mesh) => {
        if (!mesh.isMesh) return;
        const p = mesh.geometry.attributes.position;
        toCamera.multiplyMatrices(camera.matrixWorldInverse, mesh.matrixWorld);
        for (let i = 0; i < p.count; i++)
          projected.expandByPoint(vertex.fromBufferAttribute(p, i).applyMatrix4(toCamera));
      });
    if (rig.inlet && !tracks) {
      vertex.fromArray(rig.inlet).applyMatrix4(camera.matrixWorldInverse);
      projected.expandByPoint(vertex.addScalar(rig.radius));
      projected.expandByPoint(vertex.addScalar(-2 * rig.radius));
    }
    const target = projected.getCenter(vec()).applyMatrix4(camera.matrixWorld);
    camera.position.add(target.clone().sub(orbit.target));
    orbit.target.copy(target);
    camera.updateMatrixWorld();
    const extent = projected.getSize(vec());
    const y = Math.max(2.45, extent.y, (extent.x * height) / width) * 0.595,
      x = (y * width) / height;
    Object.assign(camera, {left: -x, right: x, top: y, bottom: -y});
    camera.updateProjectionMatrix();
    draw();
  }
  const resize = new ResizeObserver(() => {
    width = stage.clientWidth;
    height = stage.clientHeight;
    if (width && height) {
      renderer.setSize(width, height, false);
      fit();
    }
  });
  resize.observe(stage);
  function shift(p) {
    camera.position.add(p.clone().sub(orbit.target));
    orbit.target.copy(p);
  }
  function select(leaf) {
    focus = leaf;
    canvas.dataset.focus = leaf?.id ?? '';
    if (leaf) {
      const box = boxes.get(leaf.id);
      shift(box ? box.getCenter(vec()) : center(leaf.parts));
      const size = box?.getSize(vec());
      camera.zoom = tracks
        ? Math.min(
            orbit.maxZoom,
            Math.max(1, camera.top / Math.max(2.1, Math.min(5, size.length() * 0.56))),
          )
        : 1.65;
      camera.updateProjectionMatrix();
      draw();
    } else fit();
    onFocus(leaf, section);
  }
  function overview() {
    if (scope) applySection('all');
    select(null);
  }
  const removeTools = cameraTools(orbit, {
    fit: overview,
    draw,
    manual: () => {
      if (follow) onFocus(focus, section);
    },
    pick(e) {
      const r = canvas.getBoundingClientRect(),
        ray = new T.Raycaster();
      ray.setFromCamera(
        {x: (2 * (e.clientX - r.left)) / r.width - 1, y: 1 - (2 * (e.clientY - r.top)) / r.height},
        camera,
      );
      const visible = [];
      model.traverseVisible((mesh) => {
        if (mesh.isMesh) visible.push(mesh);
      });
      let object = ray.intersectObjects(visible, false)[0]?.object;
      while (object && object.parent !== model && object.parent !== tracks?.world)
        object = object.parent;
      const leaf = returns.get(object?.userData.owner) ?? leaves.find((l) => l.frame === object);
      select(leaf === focus ? null : leaf);
    },
  });
  function frameSection(key) {
    if (!scope) return;
    applySection(key);
    focus = null;
    canvas.dataset.focus = '';
    fit();
  }
  function locate(mesh, prior) {
    let distance = Infinity,
      nearest;
    for (const [id, box] of boxes) {
      const d = box.distanceToPoint(mesh.position) - (id === prior?.id ? 0.06 : 0);
      if (d < distance) {
        nearest = id;
        distance = d;
      }
    }
    if (distance > 1.5) return null;
    return {id: nearest, section: scope.index.get(nearest), near: true};
  }
  let watching = null;
  return {
    scope,
    paths,
    section: frameSection,
    watch(key) {
      watching = key;
    },
    fit: overview,
    focus: (id) => select(byId.get(id)),

    follow(value) {
      follow = value;
    },
    flat(value) {
      flat = value;
      orbit.enableRotate = !flat;
      select(null);
    },
    appearance(mode) {
      const blocks = mode === 'cubes';
      let count = tracks?.show(mode) ?? 0;
      for (const leaf of leaves) {
        if (leaf.bit) {
          count += leaf.bit.show(mode);
          continue;
        }
        if (!leaf.cubes && blocks) {
          leaf.cubes = shell(leaf.actual, renderer.isSoftware);
          leaf.node.add(leaf.cubes);
        }
        leaf.parts.visible = mode === 'parts';
        if (leaf.pivot) leaf.pivot.visible = leaf.parts.visible;
        leaf.actual.visible = mode === 'colliders';
        if (leaf.cubes) {
          leaf.cubes.visible = blocks;
          count += leaf.cubes.count ?? leaf.cubes.children.length;
        }
      }
      if (scope) applySection(section);
      canvas.dataset.cells = blocks ? count : 0;
      canvas.dataset.appearance = mode;
      draw();
    },
    update(snapshot) {
      const {active} = snapshot;
      for (const pose of snapshot.mechanisms ?? []) {
        const body = tracks.bodies.get(pose.id);
        if (pose.position) body.position.fromArray(pose.position);
        body.quaternion.fromArray(pose.rotation);
      }
      for (const leaf of leaves) {
        const pose = snapshot.poses?.[leaf.id] ?? snapshot.pose;
        if (leaf.bit && pose) leaf.bit.pose(pose);
        if (leaf.moving) {
          leaf.node.position.set(...(pose?.position ?? [0, 0, 0]));
          leaf.node.quaternion.set(...(pose?.rotation ?? [0, 0, 0, 1]));
        }
      }
      const activeIds = snapshot.activeIds ?? (active ? [active] : []);
      for (const id of new Set([...highlighted, ...activeIds])) {
        for (const material of byId.get(id)?.materials ?? [])
          material.emissive.set(activeIds.includes(id) ? '#645017' : '#000000');
      }
      highlighted = activeIds;
      canvas.dataset.active = activeIds.join(' ');
      for (const ball of balls) {
        const {material, mesh, halo} = ball;
        const marble = snapshot.balls.find((b) => (b.key ?? b.material) === ball.key);
        halo.dataset.token = marble?.id ?? '';
        ball.present = !!marble;
        mesh.visible = !!marble;
        halo.dataset.at = marble?.at ?? '';
        if (!marble) {
          ball.where = null;
          continue;
        }
        // A semantic token sits at a leaf marker. Only the physical solver
        // supplies continuous positions. Neither path interpolates motion.
        if (marble.position) mesh.position.set(...marble.position);
        else {
          const id = marble.at ?? active;
          const leaf = byId.get(id);
          if (!leaf) throw Error('No geometry for semantic marker ' + id);
          mesh.position.copy(boxes.get(id)?.getCenter(vec()) ?? center(leaf.actual));
          if (snapshot.balls.some((b) => b !== marble && (b.at ?? active) === id))
            mesh.position.x += material === 'C' ? 0.3 : -0.3;
        }
        if (scope)
          ball.where = marble.at
            ? {id: marble.at, section: scope.index.get(marble.at)}
            : locate(mesh, ball.where);
      }
      const present = balls.filter((b) => b.present);
      const target = present.find((b) => b.key === watching) ?? present.at(-1);
      if (follow && target) {
        if (scope && section !== 'all' && target.where && target.where.section !== section)
          frameSection(target.where.section);
        shift(target.mesh.position);
        if (scope) {
          camera.zoom = Math.min(orbit.maxZoom, Math.max(1, camera.top / 4.3));
          camera.updateProjectionMatrix();
        }
      }
      draw();
      if (scope) return {section, locations: Object.fromEntries(present.map((b) => [b.key, b.where]))};
    },
    dispose() {
      resize.disconnect();
      removeTools();
      orbit.dispose();
      scene.traverse((n) => {
        n.geometry?.dispose();
        n.material?.dispose();
        if (n.isInstancedMesh) n.dispose();
      });
      key.shadow.dispose();
      renderer.dispose?.();
      stage.replaceChildren();
    },
  };
}
