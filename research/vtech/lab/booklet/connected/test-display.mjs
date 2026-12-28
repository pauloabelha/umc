import assert from 'node:assert/strict';
import {buildBoard} from './board.mjs';
import {boardParts, boardView} from './display.mjs';

const leaves = (node) => (node.children.length ? node.children.flatMap(leaves) : [node.id]);
for (let word = 0; word < 4; word++) {
  const semantic = await buildBoard(word, {semantic: true});
  const physics = await buildBoard(word);
  try {
    // Exercise the same structured-clone boundary as the worker, including
    // both room offsets, the skins and actual triangle and collider data.
    const parts = structuredClone(boardParts(physics));
    assert.deepEqual(structuredClone(boardParts(semantic)), parts);
    assert.deepEqual([...parts.scope.index.keys()].sort(), leaves(physics.component).sort());
    const {mechanisms} = boardView(physics);
    const motors = parts.returnExp.bodies.filter((b) => b.drive);
    assert.equal(mechanisms.length, motors.length);
    for (const body of mechanisms) {
      const installed = motors.find((b) => b.id === body.id);
      assert(installed, body.id);
      const error = body.position.map((x, i) => x - installed.position[i]);
      assert(Math.hypot(...error) < 1e-6, body.id);
    }
    for (const session of [semantic, physics]) {
      session.drop('B', 'helper');
      const before = session.snapshot();
      const view = boardView(session);
      assert.equal(view.word, word);
      assert.deepEqual(view.balls.map((b) => b.key).sort(), ['helper@R0', 'helper@R1']);
      for (const ball of view.balls) {
        const source = before.balls.find((s) => s.id === ball.id);
        if (source.position)
          assert.deepEqual(
            ball.position,
            source.position.map((x) => x / 0.04),
          );
        else assert(parts.scope.index.has(ball.at));
      }
      assert.deepEqual(session.snapshot(), before);
    }
  } finally {
    semantic.dispose();
    physics.dispose();
  }
}
console.log('PASS connected display · both layers and all four starts');
