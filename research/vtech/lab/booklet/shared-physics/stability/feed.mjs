import R from '@dimforge/rapier3d-compat';
import {barrelFeed} from '../../m18/feed.mjs';
import {pitch} from '../../m18/dynamics.mjs';

// A passive extension to the octagonal bore, fixed below the collector.
// Dimensions are metres. Preserve the same eye and the original aperture.
export function guidedFeed({bottom, throat = 0.023, taper = 0, ...options}) {
  return (world, b) => {
    const f = barrelFeed(options)(world, b);
    const height = (options.y ?? 0.072) - bottom;
    if (bottom < 0.058 || !Number.isFinite(height) || height <= 0)
      throw Error('Insufficient guard clearance');
    const vertices = [],
      indices = [];
    const rings = !taper
      ? [
          [0.023, 0],
          [0.023, -height],
          [0.026, -height],
          [0.026, 0],
        ]
      : [
          [0.023, 0.005],
          [throat, 0.005 - taper],
          [throat, -height],
          [0.023, -height],
          [0.023, 0.005],
        ];
    if (taper && !(throat >= 0.013 && throat <= 0.017 && taper >= 0.008 && taper <= 0.018))
      throw Error('Taper outside the design range');
    for (const [r, y] of rings) {
      for (let i = 0; i < 8; i++) {
        const angle = ((i + 0.5) * Math.PI) / 4;
        vertices.push(r * Math.cos(angle), y, r * Math.sin(angle));
      }
    }
    for (let j = 0; j < rings.length - 1; j++)
      for (let i = 0; i < 8; i++) {
        const a = j * 8 + i,
          b = j * 8 + ((i + 1) % 8);
        indices.push(a, b, a + 8, b, b + 8, a + 8);
      }
    const owner = world.createRigidBody(
      R.RigidBodyDesc.fixed().setTranslation(...f.neck.map((v) => v * pitch)),
    );
    const d = R.ColliderDesc.trimesh(
      Float32Array.from(vertices),
      Uint32Array.from(indices),
      R.TriMeshFlags.FIX_INTERNAL_EDGES,
    )
      .setFriction(0.2)
      .setRestitution(0);
    world.createCollider(d, owner);
    f.geometry.push({
      id: 'merge3/bowl',
      color: '#8dc92f',
      position: f.neck,
      rotation: [0, 0, 0, 1],
      vertices: vertices.map((v) => v / pitch),
      indices,
    });
    return f;
  };
}
