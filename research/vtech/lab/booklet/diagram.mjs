// Small, stable 2D projection of the actual three-output wire table.
// Every edge is created from the recorded destination, never a design sketch.
import {drawShared} from './shared-diagram.mjs';
const NS = 'http://www.w3.org/2000/svg';
const make = (tag, attrs = {}, label) => {
  const e = document.createElementNS(NS, tag);
  for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v);
  if (label !== undefined) e.textContent = label;
  return e;
};
const terminals = {
  'direct-inc': {'-2': 'Done', '-3': 'Overflow', '-4': 'Unused'},
  'direct-dec': {'-2': 'Done', '-3': 'Underflow', '-4': 'Unused'},
  'direct-decjz': {'-2': 'Decremented', '-3': 'Zero', '-4': 'Unused'},
  'direct-bit': {'-2': 'Done', '-4': 'Unused'},
};
function drawOneBit(el, run, bits, cursor, cross) {
  // Both branch outlets reach the same abstract stop, but remain distinct local ports.
  // The unentered Blind port of the general switch abstraction is not a rocker inlet.
  if (run.n.wire[0] !== -2 || run.n.wire[1] !== -2) throw Error('Unexpected bit wiring');
  const pose = 1 - bits[0],
    svg = make('svg', {
      viewBox: '0 0 360 230',
      role: 'img',
      'aria-label': 'One-bit counter: one inlet and two exits',
    });
  const path = (d, active = false) =>
    make('path', {
      d,
      fill: 'none',
      stroke: active ? '#f25b2b' : '#7b897f',
      'stroke-width': active ? 5 : 3,
      'stroke-linecap': 'round',
      'stroke-linejoin': 'round',
    });
  svg.append(
    path('M180 18 V82', cursor >= 0),
    path('M180 82 L82 174 V196', cross?.out === 0),
    path('M180 82 L278 174 V196', cross?.out === 1),
  );
  const rect = make('rect', {
    x: 118,
    y: 67,
    width: 124,
    height: 70,
    rx: 10,
    fill: '#f9faf5',
    stroke: '#bec9c0',
    'stroke-width': 1.4,
    role: 'button',
    tabindex: 0,
    'data-diagram-bit': 0,
    'aria-label': 'Toggle initial bit',
  });
  rect.addEventListener('click', () =>
    el.dispatchEvent(new CustomEvent('edit-diagram-input', {detail: 0, bubbles: true})),
  );
  rect.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      rect.dispatchEvent(new MouseEvent('click'));
    }
  });
  svg.append(rect);
  svg.append(
    make('path', {d: 'M172 124 L188 124 L180 103 Z', fill: '#4c6657', 'pointer-events': 'none'}),
  );
  svg.append(
    make('path', {
      d: `M138 ${pose ? 90 : 112} L222 ${pose ? 112 : 90}`,
      stroke: '#49785b',
      'stroke-width': 10,
      'stroke-linecap': 'round',
      'pointer-events': 'none',
    }),
  );
  svg.append(
    make(
      'text',
      {x: 180, y: 60, 'text-anchor': 'middle', fill: '#29372f', 'font-size': 15, 'font-weight': 700},
      String(pose),
    ),
  );
  svg.append(
    make('text', {x: 82, y: 214, 'text-anchor': 'middle', fill: '#52665b', 'font-size': 12}, 'Left · 0'),
  );
  svg.append(
    make(
      'text',
      {x: 278, y: 214, 'text-anchor': 'middle', fill: '#52665b', 'font-size': 12},
      'Right · 1',
    ),
  );
  const pos = cursor >= 0 ? [180, 24] : cross?.out === 0 ? [82, 196] : [278, 196];
  svg.append(
    make('circle', {cx: pos[0], cy: pos[1], r: 14, fill: '#f25b2b', opacity: 0.15}),
    make('circle', {cx: pos[0], cy: pos[1], r: 7, fill: '#f25b2b'}),
  );
  el.replaceChildren(svg);
  return true;
}
export function drawDirectDiagram(el, run, bits, cursor, cross) {
  if (!run.lesson.direct || bits.length > 2) return false;
  if (run.lesson.direct === 'bit') return drawOneBit(el, run, bits, cursor, cross);
  if (run.lesson.direct === 'shared') return drawShared(el, make, run, bits, cursor, cross);
  const ordinary = run.net.kind === 'ordinary-rockers';
  const n = bits.length,
    W = 520,
    H = 280,
    svg = make('svg', {
      viewBox: n === 1 ? `100 0 320 ${H}` : `0 0 ${W} ${H}`,
      role: 'img',
      'aria-label': 'Exact logical wire diagram',
    });
  const defs = make('defs');
  for (const [id, fill] of [
    ['arr', '#82928a'],
    ['lit', '#f25b2b'],
  ]) {
    const marker = make('marker', {
      id: 'direct-' + id,
      viewBox: '0 0 10 10',
      refX: 9,
      refY: 5,
      markerWidth: 6,
      markerHeight: 6,
      orient: 'auto',
    });
    marker.append(make('path', {d: 'M0 0L10 5L0 10Z', fill}));
    defs.append(marker);
  }
  svg.append(defs);
  const x = (i) => (n === 1 ? 260 : 390 - 260 * i),
    y = 114;
  const names = terminals['direct-' + run.lesson.direct] ?? {};
  const ends = [
    ...new Set(Array.from(run.n.wire).filter((i, j) => i < 0 && (!ordinary || j % 3 !== 2))),
  ].sort((a, b) => b - a);
  const ex = (t) => [((ends.indexOf(t) + 1) * W) / (ends.length + 1), 246];
  const inlet = (i, port) => [x(i) + (ordinary ? 0 : port ? 26 : -26), y - 38];
  const outlet = (i, k) => [x(i) + (ordinary ? (k === 0 ? -28 : 28) : (k - 1) * 32), y + 38];
  for (const [i, dest] of run.n.wire.entries()) {
    if (ordinary && i % 3 === 2) continue;
    const site = Math.floor(i / 3),
      out = i % 3,
      a = outlet(site, out),
      b = dest < 0 ? ex(dest) : inlet(dest >> 1, dest & 1);
    const active = cross?.site === site && cross?.out === out,
      unused = dest === -4 && names[dest] === 'Unused';
    let d;
    if (dest < 0) d = `M${a.join(' ')} C${a[0]} 205 ${b[0]} 206 ${b.join(' ')}`;
    else {
      const bend =
        dest >> 1 === site ? x(site) + (out === 0 ? -78 : out === 1 ? 78 : 100) : (x(site) + b[0]) / 2;
      d = `M${a.join(' ')} C${a[0]} 198 ${bend} 198 ${bend} 132 S${bend} 42 ${b.join(' ')}`;
    }
    svg.append(
      make('path', {
        d,
        fill: 'none',
        stroke: active ? '#f25b2b' : '#82928a',
        'stroke-width': active ? 3.8 : 1.45,
        'stroke-dasharray': unused ? '4 5' : 'none',
        opacity: unused ? 0.48 : 1,
        'marker-end': `url(#direct-${active ? 'lit' : 'arr'})`,
      }),
    );
  }
  for (let i = 0; i < n; i++) {
    const cx = x(i),
      pose = 1 - bits[i],
      active = cursor >= 0 && cursor >> 1 === i;
    const toggle = make('rect', {
      x: cx - 72,
      y: y - 38,
      width: 144,
      height: 76,
      rx: 12,
      fill: active ? '#fffbf2' : '#fffefa',
      stroke: active ? '#e47b4f' : '#c4cec6',
      'stroke-width': active ? 2 : 1.2,
      role: 'button',
      tabindex: 0,
      'data-diagram-bit': i,
      'aria-label': 'Toggle initial ' + (n === 1 ? 'bit' : i === 0 ? 'A' : 'B'),
    });
    toggle.addEventListener('click', () =>
      el.dispatchEvent(new CustomEvent('edit-diagram-input', {detail: i, bubbles: true})),
    );
    toggle.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        toggle.dispatchEvent(new MouseEvent('click'));
      }
    });
    svg.append(toggle);
    svg.append(make('circle', {cx, cy: y + 9, r: 3, fill: '#52625a'}));
    svg.append(
      make('path', {
        d: `M${cx - 32} ${y + 9 + (pose ? -9 : 9)} L${cx + 32} ${y + 9 + (pose ? 9 : -9)}`,
        stroke: pose ? '#2563eb' : '#87968e',
        'stroke-width': 9,
        'stroke-linecap': 'round',
      }),
    );
    svg.append(
      make(
        'text',
        {
          x: cx,
          y: y - 13,
          'text-anchor': 'middle',
          'font-size': 13,
          'font-weight': 650,
          fill: '#29372f',
        },
        (n === 1 ? 'Bit' : i === 0 ? 'A · low bit' : 'B · high bit') + ' = ' + pose,
      ),
    );
    for (const [k, txt] of (ordinary ? ['In'] : ['Branch', 'Blind']).entries()) {
      const [px, py] = inlet(i, k);
      svg.append(
        make('text', {x: px, y: py - 8, 'text-anchor': 'middle', 'font-size': 10, fill: '#52665b'}, txt),
      );
    }
    for (const k of ordinary ? [0, 1] : [0, 1, 2]) {
      const [px, py] = outlet(i, k);
      svg.append(make('circle', {cx: px, cy: py, r: 3, fill: '#82928a'}));
      svg.append(
        make(
          'text',
          {x: px, y: py + 13, 'text-anchor': 'middle', 'font-size': 9, fill: '#52665b'},
          ['new 0', 'new 1', 'blind'][k],
        ),
      );
    }
  }
  for (const end of ends) {
    const [cx, cy] = ex(end);
    svg.append(make('circle', {cx, cy, r: 6, fill: cursor === end ? '#f25b2b' : '#c5cdc6'}));
    svg.append(
      make(
        'text',
        {x: cx, y: cy + 20, 'text-anchor': 'middle', 'font-size': 11, fill: '#29372f'},
        names[end] ?? 'Exit ' + end,
      ),
    );
  }
  if (cursor >= 0) {
    const [cx, cy] = inlet(cursor >> 1, cursor & 1);
    svg.append(make('circle', {cx, cy: cy - 25, r: 15, fill: '#f25b2b', opacity: 0.15}));
    svg.append(make('circle', {cx, cy: cy - 25, r: 7, fill: '#f25b2b'}));
  }
  for (const e of svg.querySelectorAll('text,circle,path')) e.setAttribute('pointer-events', 'none');
  el.replaceChildren(svg);
  return true;
}
