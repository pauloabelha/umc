// Signed distances for the contact cuboids in local cell coordinates.
// The candidate is one rigid fixture. These numbers also expose where
// separate, untrimmed moldings would fail a static fit test.
import {PITCH} from '../../m56/catalog.mjs';
import {radius} from '../shared-physics/components.mjs';
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = ([x, y, z], [i, j, k]) => [y * k - z * j, z * i - x * k, x * j - y * i];
function axes({yaw, roll}) {
  const c = Math.cos(yaw),
    s = Math.sin(yaw),
    r = Math.cos(roll),
    t = Math.sin(roll);
  return [
    [c * r, t, -s * r],
    [-c * t, r, s * t],
    [s, 0, c],
  ];
}
function extent(box, n) {
  return axes(box).reduce((sum, axis, i) => sum + box.size[i] * Math.abs(dot(n, axis)), 0) / 2;
}
export function clearance(X, rim) {
  const {
    origin,
    up: [x, y],
  } = X.strip;
  const normal = [x, y, 0];
  const walls = X.geometry.filter((s) => s.id === 'X/near' && s.size[1] === rim);
  return Math.min(
    ...walls.map(
      (s) =>
        (dot(origin, normal) - dot(s.position, normal) - extent(s, normal) - 2 * radius) * 1000 * PITCH,
    ),
  );
}
// Project the two boxes onto face normals and edge cross-products.
// A negative maximum means that every separating axis failed.
function gap(a, b) {
  const u = axes(a),
    v = axes(b);
  const normals = [...u, ...v, ...u.flatMap((x) => v.map((y) => cross(x, y)))];
  return (
    Math.max(
      ...normals
        .filter((n) => Math.hypot(...n) > 1e-9)
        .map(
          (n) =>
            (Math.abs(dot(a.position, n) - dot(b.position, n)) - extent(a, n) - extent(b, n)) /
            Math.hypot(...n),
        ),
    ) *
    1000 *
    PITCH
  );
}
export function interference(X) {
  const pieces = (kind) => X.geometry.filter((s) => s.id === X.id + '/' + kind);
  const hits = [];
  for (const [i, a] of pieces('near').entries())
    for (const [j, b] of pieces('far').entries()) {
      const mm = gap(a, b);
      if (mm < 0) hits.push({near: i, far: j, mm});
    }
  return hits;
}
