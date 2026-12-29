// Positions only. The semantic graph or the component's expanded wires
// supply both endpoints. Waypoints affect drawing, never execution.
const common = {
  S: [100, 24],
  L: [308, 24],
  D: [100, 146],
  S0: [45, 220],
  S1: [155, 220],
  0: [45, 361],
  1: [155, 361],
};
const layout = {
  relay: {
    ...common,
    B1: [308, 86],
    X1: [308, 146],
    B2: [308, 240],
    X2: [308, 302],
    Lexit: [308, 361],
  },
  single: {
    ...common,
    B: [308, 86],
    X: [308, 146],
    C: [363, 224],
    H: [256, 224],
    Lexit: [363, 361],
  },
  kit: {
    ...common,
    B1: [308, 94],
    X1: [308, 146],
    B2: [308, 245],
    X2: [308, 303],
    Lexit: [308, 361],
    join0: [100, 88],
    join1: [308, 56],
    join2: [202, 286],
    join3: [227, 245],
  },
};
const bends = {
  'X1.helper': [
    [206, 146],
    [206, 88],
    [100, 88],
  ],
  'X2.helper': [
    [406, 302],
    [406, 86],
  ],
  'D.left': [[45, 181]],
  'D.right': [[155, 181]],
  'S0.helper': [
    [98, 220],
    [98, 275],
    [214, 275],
    [214, 240],
  ],
  'S1.helper': [
    [214, 220],
    [214, 240],
  ],
  'C.return': [
    [422, 224],
    [422, 86],
  ],
  'H.data': [[256, 146]],
  'H.return': [
    [256, 286],
    [209, 286],
    [209, 86],
  ],
};
const singleBends = {
  ...bends,
  'S0.helper': [
    [98, 220],
    [98, 286],
    [209, 286],
    [209, 86],
  ],
  'S1.helper': [
    [185, 220],
    [185, 257],
    [209, 257],
    [209, 86],
  ],
  'X.control': [[363, 178]],
  'X.helper': [[256, 178]],
};
const kitBends = {
  ...bends,
  'X2.helper': [
    [406, 303],
    [406, 56],
  ],
  'X1.control': [
    [308, 184],
    [202, 184],
  ],
  'X1.helper': [
    [206, 146],
    [206, 88],
  ],
  'S0.helper': [
    [98, 220],
    [98, 286],
  ],
  'S1.helper': [
    [183, 220],
    [183, 245],
  ],
  'join2.out': [[227, 286]],
};
const names = {
  S: 'S  Branch',
  L: 'L  Blind',
  B: 'Barrel',
  B1: 'Barrel 1',
  B2: 'Barrel 2',
  0: '0',
  1: '1',
  Lexit: '2  Fixed',
};
const exits = ['0', '1', 'Lexit'];
const ns = 'http://www.w3.org/2000/svg';
function element(tag, attrs, label) {
  const e = document.createElementNS(ns, tag);
  for (const [name, value] of Object.entries(attrs)) e.setAttribute(name, value);
  if (label != null) e.textContent = label;
  return e;
}
function size(id) {
  if (id.startsWith('join')) return [10, 10];
  if (/^[XS]\d?$/.test(id) && id !== 'S') return [24, 17];
  if (['S', 'L'].includes(id)) return [48, 16];
  if (exits.includes(id)) return [id === 'Lexit' ? 43 : 23, 16];
  return [id.startsWith('B') ? 47 : 38, 20];
}
function port([x, y], [u, v], id) {
  const [w, h] = size(id);
  const scale = 1 / Math.max(Math.abs(u - x) / w, Math.abs(v - y) / h);
  return [x + (u - x) * scale, y + (v - y) * scale];
}

export function diagram(mode, edges) {
  const pos = layout[mode];
  const via = mode === 'single' ? singleBends : mode === 'kit' ? kitBends : bends;
  const width = 440;
  const svg = element('svg', {viewBox: '0 0 440 390', role: 'img', 'aria-label': 'Shared bit wiring'});
  const defs = element('defs', {});
  svg.append(defs);
  for (const color of ['idle', 'B', 'C', 'pair']) {
    const marker = element('marker', {
      id: mode + color,
      refX: 7,
      refY: 4,
      markerWidth: 8,
      markerHeight: 8,
      orient: 'auto',
      markerUnits: 'userSpaceOnUse',
    });
    marker.append(element('path', {d: 'M0 0L8 4 0 8Z', class: 'arrow ' + color}));
    defs.append(marker);
  }
  const rails = element('g', {});
  const active = element('g', {});
  svg.append(rails, active);
  const junctions = {
    relay: [
      [100, 88],
      [214, 240],
    ],
    single: [
      [209, 257],
      [209, 286],
    ],
    kit: [],
  };
  const wires = edges.map(({source, destination, from, to}) => {
    const start = pos[source],
      end = pos[destination];
    const points = via[from] ?? [];
    const d =
      'M' +
      [
        port(start, points[0] ?? end, source),
        ...points,
        port(end, points.at(-1) ?? start, destination),
      ].join(' L');
    const path = element('path', {
      d,
      'data-wire': from,
      class: 'wire idle',
      'marker-end': 'url(#' + mode + 'idle)',
    });
    path.append(element('title', {}, from + ' → ' + to));
    rails.append(element('path', {d, class: 'bridge'}), path);
    return {d, from};
  });
  for (const [cx, cy] of junctions[mode])
    rails.append(element('circle', {cx, cy, r: 3.5, class: 'pair'}));
  const nodes = new Map();
  for (const [id, [x, y]] of Object.entries(pos)) {
    const [w, h] = size(id);
    const group = element('g', {'data-place': id, transform: 'translate(' + x + ' ' + y + ')'});
    const kind = id.startsWith('join')
      ? 'join'
      : id.startsWith('B')
        ? 'bowl'
        : ['D', 'H', 'C'].includes(id)
          ? 'lever'
          : w === 24
            ? 'sort'
            : 'terminal';
    group.setAttribute('class', kind);
    group.append(
      element('rect', {x: -w, y: -h, width: w * 2, height: h * 2, rx: kind === 'lever' ? 6 : h}),
    );
    const label = element('text', {y: 5}, kind === 'join' ? 'Y' : (names[id] ?? id));
    group.append(label);
    svg.append(group);
    nodes.set(id, {group, label});
  }
  const marks = element('g', {class: 'beads'});
  svg.append(marks);
  function show({bits, paths, marbles, exit}, inlet) {
    active.replaceChildren();
    for (const {d, from} of wires) {
      const hits = paths.filter((p) => p.from === from);
      const tone = hits.length > 1 ? 'pair' : (hits[0]?.token.material ?? 'idle');
      if (hits.length)
        active.append(
          element('path', {
            d,
            class: 'wire ' + tone,
            'marker-end': 'url(#' + mode + tone + ')',
          }),
        );
    }
    for (const [id, {group, label}] of nodes) {
      if (id in bits) label.textContent = id + '  ' + bits[id];
      group.classList.toggle('selected', id === exit || id === inlet);
    }
    marks.replaceChildren();
    for (const [who, at] of Object.entries(marbles)) {
      if (!at) continue;
      const [x, y] = pos[at],
        [w, h] = size(at);
      const dx = (who === 'C' ? 1 : -1) * Math.min(w - 1, width - x - 15, x - 15);
      const bead = element('g', {
        class: who,
        'data-at': at,
        transform: 'translate(' + (x + dx) + ' ' + (y - h + 2) + ')',
      });
      bead.append(
        element('circle', {r: 16, opacity: 0.15}),
        element('circle', {r: 11}),
        element('text', {y: 4.5}, who),
      );
      marks.append(bead);
    }
  }
  return {svg, show};
}
