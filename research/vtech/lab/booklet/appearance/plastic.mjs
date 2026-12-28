// The lab's fine-grain ABS recipe (../../app.mjs). Use the same bytes without a
// DOM dependency so that tests can construct the complete assembly in Node.
import * as T from 'three';

function makeGrain() {
  const data = new Uint8Array(64 * 64 * 4);
  let seed = 991;
  for (let i = 0; i < data.length; i += 4) {
    seed = (1664525 * seed + 1013904223) >>> 0;
    data[i] = data[i + 1] = data[i + 2] = 222 + Math.floor((seed / 4294967296) * 28);
    data[i + 3] = 255;
  }
  const map = new T.DataTexture(data, 64, 64);
  map.name = 'ABS grain';
  map.wrapS = map.wrapT = T.RepeatWrapping;
  map.repeat.set(3, 3);
  map.flipY = true;
  map.generateMipmaps = true;
  map.minFilter = T.LinearMipmapLinearFilter;
  map.magFilter = T.LinearFilter;
  map.needsUpdate = true;
  return map;
}
const grain = makeGrain();

export function plastic(color, options = {}) {
  return new T.MeshPhysicalMaterial({
    color,
    roughness: 0.3,
    metalness: 0,
    clearcoat: 0.38,
    clearcoatRoughness: 0.28,
    bumpMap: grain,
    bumpScale: 0.007,
    ...options,
  });
}

// Light only the objects in the assembly. A floor would imply a support.
export function lightStudio(scene, renderer) {
  if (!renderer.isSoftware) {
    renderer.outputColorSpace = T.SRGBColorSpace;
    renderer.toneMapping = T.ACESFilmicToneMapping;
    renderer.toneMappingExposure = 1.06;
  }
  const key = new T.DirectionalLight(0xfff8ed, 2.55);
  key.position.set(-6, 10, 6);
  const fill = new T.DirectionalLight(0xd1e8ff, 1.55);
  fill.position.set(6, 5, -6);
  scene.add(key, fill, new T.HemisphereLight(0xffffff, 0xa4a5ae, 1.8));
  return key;
}

// UVs for unwrapped collision meshes used as the basis of a visual skin.
// Keep the contact mesh untouched. Cell size is in the input geometry's units.
export function withUV(geometry, cell = 1) {
  if (geometry.getAttribute('uv')) return geometry;
  const g = geometry.index ? geometry.toNonIndexed() : geometry.clone();
  const p = g.getAttribute('position');
  const uv = new T.BufferAttribute(new Float32Array(p.count * 2), 2);
  const triangle = new T.Triangle(),
    normal = new T.Vector3();
  for (let i = 0; i < p.count; i += 3) {
    triangle.setFromAttributeAndIndices(p, i, i + 1, i + 2).getNormal(normal);
    const x = Math.abs(normal.x),
      y = Math.abs(normal.y),
      z = Math.abs(normal.z);
    const u = x > y && x > z ? 2 : 0;
    const v = y >= x && y > z ? 2 : 1;
    for (let j = i; j < i + 3; j++)
      uv.setXY(j, p.getComponent(j, u) / cell, p.getComponent(j, v) / cell);
  }
  g.setAttribute('uv', uv);
  return g;
}

export function lightBounds(scene, renderer, key, center, radius) {
  // Scale the lab lighting to the actual bounds, in metres.
  if (!renderer.isSoftware) {
    key.position.multiplyScalar(radius * 0.26).add(center);
    key.target.position.copy(center);
    scene.add(key.target);
    key.castShadow = true;
    key.shadow.mapSize.set(512, 512);
    Object.assign(key.shadow.camera, {
      left: -radius,
      right: radius,
      bottom: -radius,
      top: radius,
      near: radius,
      far: radius * 5,
    });
    key.shadow.camera.updateProjectionMatrix();
    key.shadow.bias = -0.00085;
    key.shadow.normalBias = radius * 0.0027;
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = T.PCFShadowMap;
  }
}
