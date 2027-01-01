import {test} from 'node:test';
import assert from 'node:assert/strict';
import {construction, pillars} from '../src/construction.js';
import {leaf} from '../src/assembly.js';
import {series, parallel} from '../src/wiring.js';
import {checkLevels} from '../src/height.js';
import {vtech, bitMount} from '../research/vtech/lab/booklet/library/vtech.mjs';
const guide = (id) =>
  leaf({
    id,
    kind: 'guide',
    inputs: ['in'],
    outputs: ['out'],
    receive: ({token}) => ({emitted: [token], output: 'out', held: []}),
  });
const profile = (n) => ({
  id: n.id,
  size: [1, 1, 1],
  feet: [[0, 0, 0]],
  cells: [[0, 0, 0]],
  heights: {in: 0, out: 0},
  ports: {in: {cell: [0, 0, 0], face: 'west'}, out: {cell: [0, 0, 0], face: 'east'}},
});
const kit = {cubes: ['red', 'blue'], profile};
test('a discrete raise costs one cube per level per foot, including through nested groups', () => {
  const [a, b, c] = ['a', 'b', 'c'].map(guide),
    node = series('abc', series('ab', a, b), c);
  const positions = {a: {origin: [0, 2, 0]}, b: {origin: [1, 2, 0]}, c: {origin: [2, 2, 0]}};
  const cubes = [a, b, c].flatMap((n) =>
    pillars(kit, profile(n), positions[n.id].origin, 0, (i) => kit.cubes[i]),
  );
  const plan = construction(node, kit, positions, cubes);
  assert.equal(plan.cells.size, 9);
  assert.deepEqual(plan.tree.bounds, {origin: [0, 0, 0], size: [3, 3, 1]});
  assert.deepEqual(plan.tree.children[0].bounds.size, [2, 3, 1]);
  assert.equal(plan.status, 'assembled');
  assert.equal(checkLevels(node, kit).status, 'balanced');
  for (const cube of cubes)
    assert.throws(
      () =>
        construction(
          node,
          kit,
          positions,
          cubes.filter((c) => c !== cube),
        ),
      /Unsupported/,
    );
  assert.throws(
    () => construction(node, kit, positions, [...cubes, {...cubes[0], id: 'extra'}]),
    /Overlap/,
  );
  assert.throws(
    () => construction(node, kit, {...positions, b: {origin: [1, 0.5, 0]}}, cubes),
    /Invalid placement/,
  );
  assert.throws(
    () => construction(node, kit, {...positions, b: {origin: [1, 2, 0], turns: 1}}, cubes),
    /Unsupported|mate/,
  );
  assert.throws(
    () => construction(node, kit, {...positions, b: {origin: [1, 0, 0]}}, []),
    /Unsupported/,
  );
});
test('unsupported faces, gaps and illegal stock cubes fail', () => {
  const pair = series('ab', guide('a'), guide('b'));
  for (const b of [{origin: [2, 0, 0]}, {origin: [1, 0, 1], turns: 1}])
    assert.throws(() => construction(pair, kit, {a: {origin: [0, 0, 0]}, b}), /mate/);
  assert.throws(
    () => construction(pair, kit, {}, [{id: 'x', kind: 'none', cell: [0, 0, 0]}]),
    /Invalid support/,
  );
});
test('Bit envelope is preserved independently of port drop, occupancy and mounting holes', () => {
  const bit = leaf({
    id: 'bit',
    kind: 'M-08 Bit',
    stockProfile: 'M-08 Bit',
    inputs: ['in'],
    outputs: ['left', 'right'],
    receive: () => {},
  });
  const p = vtech.profile(bit);
  assert.deepEqual(p.size, [4, 3, 3]);
  assert.deepEqual(p.heights, {});
  assert.throws(() => construction(bit, vtech, {bit: {origin: [1, 1, 1]}}), /mounting points/);
  const plan = construction(bit, vtech, {bit: {origin: [0, 0, 0]}});
  assert.equal(plan.status, 'open');
  assert.equal(plan.cells.size, 0);
  assert.equal(plan.reserved.size, 36);
  assert.deepEqual(vtech.profile({kind: 'FerryElevator'}).heights, {in: 0, out: 3});
});

test('downward feed needs one adjacent upward mouth, even when both use the same projected coordinates', () => {
  const fall = {
    ...kit,
    profile: (n) => {
      const p = profile(n);
      p.ports.in.face = 'up';
      p.ports.out.face = 'down';
      return p;
    },
  };
  const node = series('pair', guide('source'), guide('receiver'));
  const positions = {source: {origin: [0, 1, 0]}, receiver: {origin: [0, 0, 0]}};
  // A support at the actual inlet would block it. Give the feeder
  // its own neighboring foot, with the mouth overhanging the target.
  const supported = {
    ...fall,
    profile: (n) =>
      n.id === 'source'
        ? {
            ...fall.profile(n),
            size: [2, 1, 1],
            cells: [
              [0, 0, 0],
              [1, 0, 0],
            ],
            feet: [[1, 0, 0]],
          }
        : fall.profile(n),
  };
  const cubes = pillars(supported, supported.profile(node.children[0]), positions.source.origin);
  assert.equal(construction(node, supported, positions, cubes).status, 'assembled');
  assert.throws(
    () => construction(node, supported, {...positions, receiver: {origin: [-1, 0, 0]}}, cubes),
    /mate/,
  );
  const flipped = {
    ...supported,
    profile: (n) => (n.id === 'receiver' ? profile(n) : supported.profile(n)),
  };
  assert.throws(() => construction(node, flipped, positions, cubes), /mate/);
});

test('every Bit raise needs an unbroken stack at each proposed mounting point', () => {
  const bit = leaf({
    id: 'A',
    kind: 'M-08 Bit',
    stockProfile: 'M-08 Bit',
    inputs: ['in'],
    outputs: ['left', 'right'],
    receive: () => {},
  });
  const part = {
    ...vtech.profile(bit),
    feet: [
      [0, 0, 1],
      [2, 0, 1],
    ],
  };
  const site = {...vtech, profile: () => part};
  for (const color of vtech.cubes) {
    for (let y = 0; y <= 8; y++) {
      const {layout, supports} = bitMount(bit, y, color);
      assert.equal(layout.status, 'open');
      assert.equal(layout.cells.size, 2 * y);
      assert.equal(layout.reserved.size, 36);
      assert.deepEqual(layout.tree.bounds.size, [4, 3 + y, 3]);
      assert.ok(supports.every((c) => c.kind === color));
      const positions = {A: {origin: [0, y, 0]}};
      for (const c of supports) {
        assert.throws(
          () =>
            construction(
              bit,
              site,
              positions,
              supports.filter((s) => s !== c),
            ),
          /Unsupported/,
        );
      }
    }
  }
  const sideways = {...part, ports: {in: {cell: [1, 2, 0], face: 'west'}}};
  assert.throws(
    () => construction(bit, {...site, profile: () => sideways}, {A: {origin: [0, 0, 0]}}),
    /Wrong inlet face/,
  );
});

test('supports meet actual feet and leave external mouths clear', () => {
  const node = guide('rail'),
    place = {origin: [0, 1, 0]};
  const part = profile(node);
  const detached = {...part, size: [2, 1, 1], feet: [[1, 0, 0]]};
  assert.throws(() => pillars(kit, detached, place.origin), /Foot in empty/);
  const col = pillars(kit, part, place.origin);
  const shaded = {...part, ports: {...part.ports, out: {cell: [0, 0, 0], face: 'down'}}};
  assert.throws(
    () => construction(node, {...kit, profile: () => shaded}, {rail: place}, col),
    /Blocked public/,
  );
  assert.throws(
    () => construction(node, kit, {rail: place, [col[0].id]: place}, col),
    /Unused placement/,
  );
});

test('local IDs may recur in different subassemblies with or without known placement', () => {
  const node = parallel('pair', parallel('X', guide('a')), parallel('Y', guide('a')));
  const missing = construction(node, kit, {});
  assert.equal(missing.tree.bounds, null);
  assert.deepEqual(missing.open, ['pair/X/a placement missing', 'pair/Y/a placement missing']);
  const built = construction(node, kit, {
    'pair/X/a': {origin: [0, 0, 0]},
    'pair/Y/a': {origin: [0, 0, 1]},
  });
  assert.equal(built.status, 'assembled');
  assert.deepEqual(built.tree.bounds.size, [1, 1, 2]);
});

test('a display name cannot grant a mounting profile to an unrelated component', () => {
  const part = options => leaf({
    id: 'unit', inputs: ['in'], outputs: ['left', 'right'], receive() {}, ...options,
  });
  assert.equal(vtech.profile(part({kind: 'M-08 Bit'})), null);
  const renamed = part({kind: 'Switch', stockProfile: 'M-08 Bit'});
  assert.deepEqual(vtech.profile(renamed).size, [4, 3, 3]);
  assert.equal(bitMount(renamed, 2).supports.length, 4);
});
