// Stationary receiver extensions clear the complete z sweep of the tray.
import R from '@dimforge/rapier3d-compat';
import {pitch} from '../../m18/dynamics.mjs';
export function attachCheeks(world, barrel, width) {
  if (!(width >= 0.026 && width <= 0.028)) throw Error('Unsupported cheek clearance');
  const owner = world.createRigidBody(
    R.RigidBodyDesc.fixed().setTranslation(...barrel.origin.map((v) => v * pitch)),
  );
  function plate(center, size) {
    world.createCollider(
      R.ColliderDesc.cuboid(...size.map((v) => v / 2))
        .setTranslation(...center)
        .setFriction(0.1)
        .setRestitution(0),
      owner,
    );
    barrel.geometry.push({
      id: 'B/receiver',
      moving: false,
      color: '#3479bd',
      position: center.map((v) => v / pitch),
      roll: 0,
      size: size.map((v) => v / pitch),
    });
  }
  for (const side of [-1, 1]) {
    // Receiver side faces are at ±19.6 mm. Join them to both fixed cheeks.
    plate([0.028, -0.0785, (side * (width + 0.0196)) / 2], [0.044, 0.003, width - 0.0196]);
    plate([0.004, -0.011, side * (width + 0.0015)], [0.12, 0.138, 0.003]);
  }
}
