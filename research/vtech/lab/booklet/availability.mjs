import {decjzInventory} from './decjz-contract.mjs';
import {sharedRoomInventory} from './shared-room-contract.mjs';

// Each entry names a running experiment and the limit of its evidence.
// Compiled lessons have distinct IDs even when a direct circuit has the same name.
const candidates = {
  'direct-bit': 'Gravity turns the M-08 rocker. Its hinge, rails and stops are estimates.',
  'simple-loop': 'One wheel lifts the marble 60 mm. Wheel and ramp joints still need measurements.',
  'direct-loop':
    'One wheel serves both exits. Its rotor, Y junction, rim and supports need measurements.',
  'direct-counter': 'The 13-wheel model runs. Clearance checks found intersecting surfaces.',
  'direct-inc': 'Two M-08 rockers pass the carry. The high-bit capture neck is unmeasured.',
  'direct-dec': 'Two M-08 rockers pass the borrow. The high-bit capture neck is unmeasured.',
  'direct-problem': 'This experiment runs ordinary DEC. After underflow, a second drop leaves 10.',
  merge: 'Two ramps feed one bowl. The downstream spiral misses some arrivals.',
  barrel: 'The tray tips under a pair of marbles. It can fail to return to its ready position.',
  magnetic: 'The M-56 model separates B and C. The magnetic field and entry speed need measurements.',
  'direct-shared': 'B waits in the barrel. Each request sends C. Longer sequences can lose B.',
};

export function layersFor(id, run, traces) {
  return {
    source: traces?.source ? 'ready' : 'absent',
    isa: traces?.isa ? 'ready' : 'absent',
    umc: run ? 'ready' : 'absent',
    native: 'ready',
    physics: Object.hasOwn(candidates, id) ? 'candidate' : 'open',
  };
}

export function explainPhysics(host, id, run, navigate, inspect) {
  const note = document.createElement('p');
  note.className = 'caption';
  host.append(note);
  if (Object.hasOwn(candidates, id)) {
    note.textContent = candidates[id];
    if (id !== 'direct-shared') return;
  }

  const links = document.createElement('div');
  links.className = 'shared-physical-parts';
  host.append(links);
  function button(label, action) {
    const b = document.createElement('button');
    b.type = 'button';
    b.textContent = label;
    b.onclick = action;
    links.append(b);
  }

  if (id === 'direct-shared' || id === 'direct-decjz') {
    const pair = id === 'direct-decjz';
    const i = pair ? decjzInventory : sharedRoomInventory;
    note.textContent += pair
      ? `No connected physics assembly yet. ${i.rooms} shared bits · ${i.internalRoomRoutes} room routes · ${i.boardConnections} board wires. The rooms need a working handoff.`
      : ` ${i.connections} actual semantic connections.`;
    note.textContent += ' Stock port fit, repeated discharge and magnetic handoff remain open.';
    for (const [label, target] of [
      [i.rockers + ' × M-08 rocker', 'direct-bit'],
      [i.barrels + ' × M-18 barrel', 'barrel'],
      [i.sorters + ' × M-56 sorter', 'magnetic'],
      [i.merges + ' × merge', 'merge'],
    ])
      button(label, () => navigate(target));
    if (pair) button('Inspect one shared bit', () => navigate('direct-shared'));
    button('Inspect fixed wiring', inspect);
    return;
  }

  const count = run.n.initial.length;
  const {barrels, sorters} = sharedRoomInventory;
  note.textContent = `Assembly open. ${count} shared switches need ${count * barrels} tipping barrels and ${count * sorters} sorters. Tracks between rooms and returns inside each room still need verification.`;
  button('Inspect wiring', inspect);
  button('Shared bit', () => navigate('direct-shared'));
  button('Barrel', () => navigate('barrel'));
  button('Sorter', () => navigate('magnetic'));
}
