import chapters from './chapters.json' with {type: 'json'};
import {sharedRoomInventory} from './shared-room-contract.mjs';
const git = 'https://github.com/pauloabelha/umc/blob/main/';
const lab = 'research/vtech/lab/',
  course = 'research/vtech/papers/umc-course/';
const files = {merge: 'merge/dynamics.mjs', barrel: 'm18/dynamics.mjs', magnetic: '../m56/physics.mjs'};
const wires = {
  inc: 'm08/board.mjs',
  dec: 'm08/board.mjs',
  loop: 'loop/assembly.mjs',
  bit: 'm08/assembly.mjs',
  counter: 'loop/assembly.mjs',
  shared: 'audit/leaf-net.mjs',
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
  add('Source', git + src);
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
  add('Evidence', git + lab + 'booklet/README.md');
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
    ' sorters. The barrel still misses repeat releases. A measured track from its outlet to the first sorter is missing.';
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
