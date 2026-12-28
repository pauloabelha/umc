import chapters from './chapters.json' with {type: 'json'};
import {sharedRoomInventory} from './shared-room-contract.mjs';
export const git = 'https://github.com/pauloabelha/umc/blob/feature/recursive-component-algebra/';
const lab = 'research/vtech/lab/',
  course = 'research/vtech/papers/umc-course/';
const files = {merge: 'merge/dynamics.mjs', barrel: 'm18/dynamics.mjs', magnetic: '../m56/physics.mjs'};
const wires = {
  inc: 'm08/board.mjs',
  dec: 'm08/board.mjs',
  loop: 'compact/assembly.mjs',
  bit: 'm08/assembly.mjs',
  counter: 'loop/assembly.mjs',
  shared: 'library/powered.mjs',
};
export function references(id, run) {
  const nav = document.getElementById('references');
  nav.replaceChildren();
  function add(label, href) {
    const a = document.createElement('a');
    a.textContent = label;
    a.href = href;
    a.target = '_blank';
    a.rel = 'noopener';
    nav.append(a);
  }
  const [page] = chapters[id] ?? [],
    kind = run?.lesson.direct;
  if (id === 'direct-shared') add('Shorter returns', git + lab + 'booklet/compact-room/protocol.md');
  if (id === 'magnetic')
    add(
      'M-56 · manual p. 7',
      'https://www.vtech.co.uk/assets/data/products/%7B6A28158E-9641-49D0-BC3F-A8B8A3FB8E87%7D/manuals/571603-Magnetic-Dino-full-manual-2025-UPDATE-FINAL.pdf#page=7',
    );
  if (id === 'simple-loop') {
    add('PDF · related loop, p. 7', '/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=7');
    add('Source', git + lab + 'booklet/loop/simple.mjs');
    add('Wiring', git + 'src/simulator/catalog.js');
    add('Evidence', git + lab + 'booklet/loop/simple.jsonl');
    return;
  }
  if (page)
    add(
      'PDF · ' + page,
      id === 'direct-bidirectional'
        ? document.getElementById('chapter').href
        : '/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=' + page,
    );
  if (id === 'dec')
    add('PDF · related DEC, p. 10', '/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=10');
  const src = files[id]
    ? lab + 'booklet/' + files[id]
    : kind
      ? ['inc', 'dec', 'counter', 'decjz'].includes(kind)
        ? course + 'primitives/two-bit.mjs'
        : kind === 'fixed-counter'
          ? course + 'primitives/fixed-wiring-six.mjs'
          : kind === 'bidirectional'
            ? course + 'primitives/bidirectional-two-bit.mjs'
            : lab + 'booklet/model.mjs'
      : course + 'lessons/' + (id === 'jump' ? 'jump-source' : id) + '.mjs';
  add('Source', git + (id === 'direct-shared' ? lab + 'booklet/shared-physics/room.mjs' : src));
  add(
    'Wiring',
    git +
      (files[id]
        ? lab + 'booklet/mechanisms/assembly.mjs'
        : wires[kind]
          ? lab + 'booklet/' + wires[kind]
          : kind
            ? src
            : course + 'engine/vertical-slices/compilers/marbly-to-umc.mjs'),
  );
  add(
    kind ? 'Board proof' : 'Room proof',
    git +
      (kind ? lab + 'booklet/audit/Boards.lean' : 'research/shared-toggle/universality/OneBarrel.lean'),
  );
  const evidence = {
    barrel: 'm18/README.md',
    merge: 'merge/PROTOCOL.md',
    'direct-bit': 'm08/README.md',
    'direct-loop': 'compact/README.md',
    'direct-counter': 'loop/README.md',
    'direct-shared': 'shared-physics/PROTOCOL.md',
  };
  add('Evidence', git + lab + 'booklet/' + (evidence[id] ?? 'README.md'));
}
export function physicalGap(root, run, navigate, inspect) {
  const count = run.n.initial.length,
    i = sharedRoomInventory;
  const p = document.createElement('p');
  p.textContent =
    'Assembly open. This wiring needs ' +
    count +
    ' shared switches, ' +
    count * i.barrels +
    ' tipping barrels and ' +
    count * i.sorters +
    ' sorters. Track placement between rooms and reliable returns inside each room still need verification.';
  root.append(p);
  const links = document.createElement('div');
  links.className = 'shared-physical-parts';
  root.append(links);
  for (const [label, fn] of [
    ['Inspect wiring', inspect],
    ['Shared bit', () => navigate('direct-shared')],
    ['Barrel', () => navigate('barrel')],
    ['Sorter', () => navigate('magnetic')],
  ]) {
    const b = document.createElement('button');
    b.textContent = label;
    b.onclick = fn;
    links.append(b);
  }
}
