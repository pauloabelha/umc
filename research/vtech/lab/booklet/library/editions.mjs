// Publication data for each component. These observations describe the
// published experiment. A caption never grants an executable capability.
const book = 'research/vtech/lab/booklet/';
const course = 'research/vtech/papers/umc-course/';
const proofs = 'research/shared-toggle/universality/';
const roomProof = ['Room proof', proofs + 'OneBarrel.lean'];
const boardProof = ['Board proof', book + 'audit/Boards.lean'];
const twoBit = course + 'primitives/two-bit.mjs';
const compiler = course + 'engine/vertical-slices/compilers/marbly-to-umc.mjs';

function files(source, wiring, evidence = 'README.md', proof = boardProof) {
  return [
    ['Source', source], ['Wiring', wiring], ...(proof ? [proof] : []),
    ['Evidence', book + evidence],
  ];
}
function registered(name) {
  const source = course + 'primitives/' + name + '.mjs';
  return files(source, source);
}
function checked(name) {
  return [['Source', book + 'library/' + name + '.mjs'], ['Executed checks', book + 'library/test-' + name + '.mjs']];
}
function device(source, evidence) {
  return files(book + source, book + 'mechanisms/assembly.mjs', evidence, roomProof);
}
function sharedCaption(component) {
  const guides = component.children.filter(child => child.kind === 'Passive Y').length;
  const n = component.wires.length;
  return 'B waits in the barrel. Each request sends C. ' + (guides
    ? 'This layout uses ' + guides + ' custom Y guides and ' + n + ' core connections.'
    : 'Longer sequences can lose B. ' + n + ' actual semantic connections.');
}

const editions = new Map(Object.entries({
  'direct-loop': {
    note: 'One wheel serves both exits. Its rotor, Y junction, rim and supports need measurements.',
    files: files(book + 'model.mjs', book + 'compact/assembly.mjs', 'compact/README.md'),
  },
  'direct-bit': {
    label: 'M-08 rocker',
    note: 'Gravity turns the M-08 rocker. Its hinge, rails and stops are estimates.',
    files: files(book + 'model.mjs', book + 'm08/assembly.mjs', 'm08/README.md'),
  },
  merge: {
    label: 'merge', unit: true,
    note: 'Two ramps feed one bowl. The downstream spiral misses some arrivals.',
    files: device('merge/dynamics.mjs', 'merge/PROTOCOL.md'),
  },
  'simple-loop': {
    note: 'One wheel lifts the marble 60 mm. Wheel and ramp joints still need measurements.',
    files: files(book + 'loop/simple.mjs', 'src/simulator/catalog.js', 'loop/simple.jsonl', null),
  },
  'direct-counter': {
    note: 'The 13-wheel model runs. Clearance checks found intersecting surfaces.',
    files: files(twoBit, book + 'loop/assembly.mjs', 'loop/README.md'),
  },
  'direct-inc': {
    note: 'Two M-08 rockers pass the carry. The high-bit capture neck is unmeasured.',
    files: files(twoBit, book + 'm08/board.mjs'),
  },
  'direct-dec': {
    note: 'Two M-08 rockers pass the borrow. The high-bit capture neck is unmeasured.',
    files: files(twoBit, book + 'm08/board.mjs'),
  },
  'direct-problem': {
    note: 'This experiment runs ordinary DEC. After underflow, a second drop leaves 10.',
    files: files(twoBit, book + 'm08/board.mjs'),
  },
  barrel: {
    label: 'M-18 barrel', unit: true,
    note: 'The tray tips under a pair of marbles. It can fail to return to its ready position.',
    files: device('m18/dynamics.mjs', 'm18/README.md'),
  },
  magnetic: {
    label: 'M-56 sorter', unit: true,
    note: 'The M-56 model separates B and C. The magnetic field and entry speed need measurements.',
    links: [
      ['M-56 paths · 571600 p. 3', 'https://www.vtechkids.com/assets/data/products/%7B177B35F1-9A16-8112-E063-0A7104678112%7D/manuals/571600_Constuction_Plans.pdf#page=3'],
      ['M-56 mounting · 571603 p. 7', 'https://www.vtech.co.uk/assets/data/products/%7B6A28158E-9641-49D0-BC3F-A8B8A3FB8E87%7D/manuals/571603-Magnetic-Dino-full-manual-2025-UPDATE-FINAL.pdf#page=7'],
    ],
    files: device('../m56/physics.mjs'),
  },
  'direct-shared': {
    label: 'shared bit', template: true, note: sharedCaption,
    incomplete({rooms, roomRoutes, boardWires}) {
      return {
        reason: rooms > 1
          ? `The ${rooms.toLocaleString('en-US')} shared bits need connected return tracks and verified handoffs.`
          : 'The shared bit needs a verified connection to its return tracks.',
        note: `${rooms} shared ${rooms === 1 ? 'bit' : 'bits'} · ${roomRoutes} internal routes · ${boardWires} board wires from Shared Bit outlets.`,
      };
    },
    links: [['Shorter returns', book + 'compact-room/protocol.md']],
    files: files(book + 'shared-physics/room.mjs', book + 'library/powered.mjs', 'shared-physics/PROTOCOL.md'),
    versions: {
      shared: {
        links: [['Shared returns', book + 'joint-room/bank.mjs']],
        files: files(book + 'shared-physics/room.mjs', book + 'joint-room/contract.mjs', 'joint-room/README.md',
          ['Return proof', book + 'joint-room/SharedReturns.lean']),
      },
      relay: {
        pageIndex: -1,
        files: files(book + 'relay/semantic.mjs', book + 'relay/wiring.mjs', 'relay/README.md',
          ['Room proof', proofs + 'Relay.lean']),
      },
    },
  },
  'rf-bit': {
    note: 'Connected RF-bit candidate. Actual gravity, drives and contacts. Custom Merge and connecting tracks. Stock construction remains unverified.',
    files: [...checked('rf-bit'), ['Physics study', book + 'rf-physics/README.md']],
  },
  'rf-decjz': {files: checked('rf-bit')},
  'shared-from-rf': {files: checked('shared-from-rf')},
  'direct-decjz': {
    note: 'Both helpers must return before the next request. One shaft timing test sent C through a helper lane. The model rejected the run even though the exit read Zero.',
    links: [['Physics', book + 'connected/board.mjs']],
    files: files(twoBit, book + 'connected/contract.mjs', 'discharge/README.md'),
  },
  'direct-bidirectional': {files: registered('bidirectional-two-bit')},
  'direct-fixed-counter': {files: registered('fixed-wiring-six')},
  jump: {files: files(course + 'lessons/jump-source.mjs', compiler, undefined, roomProof)},
}));

export function edition(id, option) {
  const base = editions.get(id);
  return base?.versions?.[option] ?? base;
}

export function programFiles(id) {
  return files(course + 'lessons/' + id + '.mjs', compiler, undefined, roomProof);
}
