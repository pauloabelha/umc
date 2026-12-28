// Cross sections of the installed room. These sets determine what is drawn.
// No section owns a second layout, clock, token or transition.
export const sections = {
  memory: {
    name: 'Bit',
    direction: [5, 6, 13],
    parts: ['merge4', 'D', 'S0', 'S1'],
    note: 'The two inputs merge above D. After the flip, the magnet lets C leave by 0 or 1. B returns to the barrel.',
  },
  pair: {
    name: 'Barrel',
    direction: [5, 5, 13],
    parts: ['B', 'X', 'C', 'H'],
    note: 'The tray tips when B and C meet. The magnet separates them. The two rockers count the meetings.',
  },
  feed: {
    name: 'Merges',
    direction: [10, 5, 9],
    parts: ['merge0', 'merge1', 'merge2', 'merge3'],
  },
};

export function roomSections(board, routes) {
  const index = new Map(),
    byName = new Map();
  function add(key, info, ids) {
    if (!ids.length || byName.has(key)) throw Error('Invalid room section ' + key);
    byName.set(key, {...info, key, ids});
    for (const id of ids) {
      if (index.has(id)) throw Error('Repeated room part ' + id);
      index.set(id, key);
    }
  }
  for (const [key, info] of Object.entries(sections)) {
    const ids = board.children.filter((p) => info.parts.includes(p.id.split('/')[0])).map((p) => p.id);
    if (key === 'feed') {
      const inlet = (name) => board.entries[name].split('/')[0];
      const note =
        'Blind enters at ' + inlet('L') + '. The resident B starts at ' + inlet('helper') + '.';
      add(key, {...info, note}, ids);
    } else add(key, info, ids);
  }
  for (const {port, parts, sources = [port]} of routes) {
    const wheels = parts.filter((p) => p.kind === 'FerryElevator');
    const key = port.split('.')[0];
    const names = sources.map((s) => s.split('.')[0]);
    const material = [...new Set(names.map((name) => (name === 'C' ? 'C' : 'B')))].join(' then ');
    const label = names.join(' + ');
    add(
      key,
      {
        name: label + ' return',
        direction: [10, 6, -4],
        material,
        note: port + ' · ' + wheels.length + ' powered wheels lift ' + material + ' to the barrel feed.',
      },
      parts.map((p) => p.id),
    );
  }
  for (const n of board.children) if (!index.has(n.id)) throw Error('Unassigned room part ' + n.id);
  return {
    index,
    byName,
    coreNote:
      'The lower rocker stores the bit. Two upper rockers count meetings in the barrel. Choose All tracks to see the returns.',
    shortNames: {
      'B/tray': 'tray',
      'B/receiver': 'barrel outlet',
      D: 'shared bit',
      C: 'control lever',
      H: 'helper lever',
    },
  };
}
