// Taller walls on the existing pivot. Keep the measured effective mass
// of each wall and its bottom edge. The changed inertia belongs to Rapier.
import {pitch} from '../../m18/dynamics.mjs';

export function extendTray({geometry, mover: tray}, crest) {
  if (!Number.isFinite(crest) || crest < 0 || crest > 0.026) throw Error('Unsupported tray crest');
  let walls = 0;
  for (const [index, part] of geometry.entries()) {
    if (!part.moving || !part.position[2]) continue;
    if (crest > 0.014 && index < 6) continue;
    const collider = tray.collider(index),
      mass = collider.mass();
    const half = crest / (2 * pitch);
    part.position[0] -= half * Math.sin(part.roll);
    part.position[1] += half * Math.cos(part.roll);
    part.size[1] += 2 * half;
    const vector = (values) => ({x: values[0] * pitch, y: values[1] * pitch, z: values[2] * pitch});
    collider.setHalfExtents(vector(part.size.map((n) => n / 2)));
    collider.setTranslationWrtParent(vector(part.position));
    collider.setMass(mass);
    walls++;
  }
  if (walls !== (crest > 0.014 ? 8 : 12)) throw Error('Missing tray wall');
}
