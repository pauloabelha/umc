import assert from 'node:assert/strict';
import {board} from '../m08/board.mjs';
import {makeLoop} from '../loop/assembly.mjs';
import {buildDisplay} from '../part-view.mjs';

let boards = 0,
  rockers = 0;
function check(exp, count, loop = false) {
  const {world, bodies, show} = buildDisplay(exp, loop);
  const owners = world.children.map((g) => g.userData.owner);
  assert.deepEqual(new Set(owners), new Set(exp.parts.map((p) => p.id)));
  assert.equal(world.children.length, exp.bodies.length);
  assert.equal(bodies.size, exp.bodies.length);
  const hinges = world.children.filter((g) => g.name.endsWith('/rocker'));
  assert.equal(hinges.length, count);
  const bowls = [];
  world.traverseVisible((mesh) => {
    if (!mesh.isMesh) return;
    if (mesh.geometry.type === 'LatheGeometry') bowls.push(mesh);
    assert.equal(mesh.material.bumpMap?.name, 'ABS grain', mesh.name);
    for (const key of ['position', 'normal', 'uv']) {
      const a = mesh.geometry.getAttribute(key);
      assert(a && a.count && a.array.every(Number.isFinite), key);
    }
  });
  // Each Bit gets one mouth. An incoming funnel replaces the free-drop lip.
  assert.equal(bowls.length, count);
  const material = hinges[0].getObjectByName('parts').children[0].material;
  hinges[0].rotateZ(0.19);
  world.updateMatrixWorld(true);
  const before = world.children.map((g) => g.matrixWorld.clone());
  for (const mode of ['colliders', 'cubes', 'parts']) {
    const cells = show(mode);
    assert.equal(cells > 0, mode === 'cubes');
    world.updateMatrixWorld(true);
    for (const [i, g] of world.children.entries()) {
      assert(g.visible && g.matrixWorld.equals(before[i]));
      assert.deepEqual(
        g.children.filter((child) => child.visible).map((child) => child.name),
        [mode],
      );
    }
  }
  show('parts', true);
  assert(hinges.every((g) => g.visible));
  assert.equal(hinges[0].getObjectByName('parts').children[0].material, material);
  assert(
    world.children
      .filter((g) => g.name.includes('/cheek') || g.name.endsWith('/bowl'))
      .every((g) => !g.visible),
  );
  boards++;
  rockers += count;
}
for (const op of ['bit', 'inc', 'dec']) {
  const count = op === 'bit' ? 1 : 2;
  for (let word = 0; word < 2 ** count; word++) check(board(op, word), count);
}
for (const counter of [false, true]) {
  for (const cut of [false, true]) {
    const exp = makeLoop({counter, cut});
    assert.equal(exp.parts.filter((p) => p.id.endsWith('-back')).length, cut ? 0 : counter ? 3 : 2);
    check(exp, counter ? 2 : 1, true);
  }
}
console.log({boards, rockers});
