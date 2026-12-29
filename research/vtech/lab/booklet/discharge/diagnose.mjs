// Run against the pre-relief assembly in earlier.sh. Identify bodies
// by the installed shaft position and admission, never by solver order.
import assert from 'node:assert/strict';
import {buildBoard} from '../connected/board.mjs';
import {Vector3, Quaternion} from 'three';
const opts = {word: 1, count: 2, delay: -0.25, offset: -0.025};
let world;
const rig = await buildBoard(opts.word, {
  ...opts,
  onInstall(w) {
    world = w;
  },
});
try {
  const part = rig.rooms[0].returnExp.bodies.find((b) => b.id === 'P-lift1/rotor');
  const base = new Vector3(...part.position),
    unrotate = new Quaternion(...part.rotation).invert();
  const rel = (body) => new Vector3().copy(body.translation()).sub(base);
  const mm = (p) => p.toArray().map((v) => +(v * 1e3).toFixed(3));
  const path = [];
  for (let k = 0; k <= opts.count; k++) {
    const before = new Set();
    world.forEachRigidBody((b) => before.add(b.handle));
    rig.drop(k ? 'C' : 'B', k ? 'in' : 'helper', opts.offset);
    let wheel, ball;
    world.forEachRigidBody((b) => {
      if (b.isKinematic() && rel(b).length() < 0.00001) wheel = b;
      if (b.isDynamic() && !before.has(b.handle)) ball = b;
    });
    assert(wheel && ball);
    while (rig.status === 'running') {
      rig.step();
      if (k !== 2 || rig.tick < 57836 || !ball.isValid() || rig.tick > 71000) continue;
      if (rig.tick % 48 && !(rig.tick < 58200 && rig.tick % 4 === 0)) continue;
      const p = rel(ball).applyQuaternion(unrotate),
        q = rel(ball).applyQuaternion(new Quaternion().copy(wheel.rotation()).invert());
      path.push([rig.tick, ...mm(p), ...mm(q), +(Math.hypot(p.x, p.y) * 1000).toFixed(3)]);
    }
  }
  console.log(JSON.stringify({opts, path, history: rig.history}));
} finally {
  rig.dispose();
}
