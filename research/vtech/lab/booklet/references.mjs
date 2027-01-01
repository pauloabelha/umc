import chapters from './chapters.json' with {type: 'json'};
export const git = 'https://github.com/pauloabelha/umc/blob/main/';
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
  decjz: 'connected/contract.mjs',
};
export function references(id, run, option) {
  const shared = id === 'direct-shared' && option === 'shared';
  const links = [];
  const add = (label, href) => links.push({label, href, chapter: label.startsWith('PDF')});
  const relay = id === 'direct-shared' && option === 'relay';
  const page = chapters[id]?.at(relay ? -1 : 0),
    kind = run?.lesson.direct;
  if (['rf-bit','rf-decjz','shared-from-rf'].includes(id)) {
    add('PDF · '+page,'/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page='+page);
    const name=id==='shared-from-rf'?'shared-from-rf':'rf-bit';
    add('Source',git+lab+'booklet/library/'+name+'.mjs');
    add('Executed checks',git+lab+'booklet/library/test-'+name+'.mjs');
    if(id==='rf-bit')add('Physics study',git+lab+'booklet/rf-physics/README.md');
    return links;
  }
  if (relay) {
    add('PDF · ' + page, '/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=' + page);
    add('Source', git + lab + 'booklet/relay/semantic.mjs');
    add('Wiring', git + lab + 'booklet/relay/wiring.mjs');
    add('Room proof', git + 'research/shared-toggle/universality/Relay.lean');
    add('Evidence', git + lab + 'booklet/relay/README.md');
    return links;
  }
  if (id === 'direct-decjz') add('Physics', git + lab + 'booklet/connected/board.mjs');
  if (shared) add('Shared returns', git + lab + 'booklet/joint-room/bank.mjs');
  else if (id === 'direct-shared')
    add('Shorter returns', git + lab + 'booklet/compact-room/protocol.md');
  if (id === 'magnetic') {
    add(
      'M-56 paths · 571600 p. 3',
      'https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=3',
    );
    add(
      'M-56 mounting · 571603 p. 7',
      'https://www.vtech.co.uk/assets/data/products/%7B6A28158E-9641-49D0-BC3F-A8B8A3FB8E87%7D/manuals/571603-Magnetic-Dino-full-manual-2025-UPDATE-FINAL.pdf#page=7',
    );
  }
  if (page) add('PDF · ' + page, '/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=' + page);
  if (id === 'simple-loop') {
    add('Source', git + lab + 'booklet/loop/simple.mjs');
    add('Wiring', git + 'src/simulator/catalog.js');
    add('Evidence', git + lab + 'booklet/loop/simple.jsonl');
    return links;
  }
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
          ? lab + 'booklet/' + (shared ? 'joint-room/contract.mjs' : wires[kind])
          : kind
            ? src
            : course + 'engine/vertical-slices/compilers/marbly-to-umc.mjs'),
  );
  add(
    shared ? 'Return proof' : kind ? 'Board proof' : 'Room proof',
    git +
      (shared
        ? lab + 'booklet/joint-room/SharedReturns.lean'
        : kind
          ? lab + 'booklet/audit/Boards.lean'
          : 'research/shared-toggle/universality/OneBarrel.lean'),
  );
  const evidence = {
    barrel: 'm18/README.md',
    merge: 'merge/PROTOCOL.md',
    'direct-bit': 'm08/README.md',
    'direct-loop': 'compact/README.md',
    'direct-counter': 'loop/README.md',
    'direct-decjz': 'discharge/README.md',
    'direct-shared': shared ? 'joint-room/README.md' : 'shared-physics/PROTOCOL.md',
  };
  add('Evidence', git + lab + 'booklet/' + (evidence[id] ?? 'README.md'));
  return links;
}
