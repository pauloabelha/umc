// Layout coordinates belong only to the drawing. Every edge takes its
// destination from the machine and its highlight from an observed crossing.
import {drawShared} from './shared-diagram.mjs';

const ink = '#24483d',
  quiet = '#566e63',
  live = '#ed592b',
  wire = '#90a49a';
function make(tag, attrs, text) {
  const node = document.createElementNS('http://www.w3.org/2000/svg', tag);
  for (const [key, value] of Object.entries(attrs)) node.setAttribute(key, value);
  if (text !== undefined) node.textContent = text;
  return node;
}
const label = (x, y, text, size = 14, color = ink, weight = 600) =>
  make(
    'text',
    {
      x,
      y,
      stroke: 'none',
      'text-anchor': 'middle',
      fill: color,
      'font-weight': weight,
      'font-size': size,
      'pointer-events': 'none',
    },
    text,
  );
const dot = (cx, cy, r, fill, opacity = 1) =>
  make('circle', {cx, cy, r, fill, opacity, stroke: 'none', 'pointer-events': 'none'});

// Read the board contract and the actual terminal destinations. A chapter
// can reuse the same board under any title or navigation key.
export function directLayout({protocol, n}) {
  if (!protocol || n.initial.length > 2) return null;
  const limit = protocol.exitLabels?.[-3] ?? 'Limit';
  return {
    shared: !protocol.place,
    loop: !!protocol.repeat,
    // Put Done below the high bit's outlet that is wired to it.
    doneOnRight: n.wire[3 * (n.initial.length - 1) + 1] === -2,
    limitLabel: limit === limit.toUpperCase() ? limit.charAt(0) + limit.slice(1).toLowerCase() : limit,
  };
}

export function drawDirectDiagram(el, run, bits, cursor, cross) {
  const layout = directLayout(run);
  if (!layout) return false;
  const {shared} = layout;
  const height = bits.length === 1 ? 240 : shared ? 320 : 290;
  const svg = make('svg', {
    viewBox: '0 0 360 ' + height,
    role: 'group',
    'aria-label': run.lesson.title + ' · wiring',
  });
  const routes = make('g', {'pointer-events': 'none'}),
    highlight = make('g', {'pointer-events': 'none'});
  svg.append(routes, highlight);
  const active = (site, out) => cross?.site === site && cross.out === out;
  function line(d, lit = false) {
    return make('path', {
      d,
      fill: 'none',
      stroke: lit ? live : wire,
      'stroke-width': lit ? 3.5 : 2.5,
      'stroke-linecap': 'round',
      'stroke-linejoin': 'round',
    });
  }
  // Inputs and outputs of a switch are numbered by the S/L machine.
  // Ordinary rockers have two exposed outlets and no Blind entrance.
  function connect(site, out, route) {
    const dest = run.n.wire[3 * site + out],
      lit = active(site, out);
    const d = route(dest);
    if (!d) throw Error('No drawing for outlet ' + site + '.' + out + ' → ' + dest);
    const edge = line(d);
    Object.assign(edge.dataset, {site, out, next: dest, active: lit});
    routes.append(edge);
    // A return may share a segment with another wire. Keep it lit all the way.
    if (lit) highlight.append(line(d, true));
  }
  function inlet(x, y, port, on = cursor === port) {
    svg.append(
      line(`M${x} ${y - 20}v15`, on),
      make('path', {d: `M${x - 5} ${y - 9}l5 9 5 -9Z`, fill: on ? live : wire}),
    );
    if (on) svg.append(dot(x, y - 20, 13, live, 0.15), dot(x, y - 20, 7, live));
  }
  function exit(x, y, text, on) {
    svg.append(
      dot(x, y, on ? 6 : 4, on ? live : wire),
      label(x, y + 22, text, 15, on ? ink : quiet, on ? 750 : 550),
    );
  }
  function cell(site, x, y, width, h) {
    const selected = cursor >= 0 && cursor >> 1 === site,
      pose = 1 - bits[site];
    const box = make('g', {
      role: 'button',
      tabindex: 0,
      'aria-pressed': pose === 1,
      'data-diagram-bit': site,
      'aria-label': 'Toggle initial ' + (bits.length === 1 ? 'bit' : site ? 'B' : 'A'),
    });
    box.append(
      make('rect', {
        x,
        y,
        width,
        height: h,
        rx: 12,
        fill: selected ? '#fffaf1' : '#eaf0e9',
        stroke: selected ? live : '#b8cabb',
        'stroke-width': selected ? 1.8 : 1.25,
      }),
    );
    const edit = () =>
      el.dispatchEvent(new CustomEvent('edit-diagram-input', {detail: site, bubbles: true}));
    box.onclick = edit;
    box.onkeydown = (e) => {
      if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        edit();
      }
    };
    svg.append(box);
    const cx = x + width - 49,
      cy = y + h / 2 - (shared ? 0 : 7);
    box.append(dot(cx, cy, shared ? 16 : 18, ink), label(cx, cy + 7, pose, 21, 'white', 700));
    if (bits.length === 2) box.append(label(x + 61, cy + 6, site ? 'B · high bit' : 'A · low bit', 16));
    else if (shared) box.append(label(x + 73, cy + 6, 'Stored bit', 17));
    else {
      const mid = x + 56;
      box.append(
        make('path', {
          d: `M${mid - 9} ${cy + 14}l9 -17 9 17Z`,
          fill: quiet,
          stroke: 'none',
        }),
        make('path', {
          d: `M${mid - 33} ${cy + (pose ? -10 : 6)}l66 ${pose ? 16 : -16}`,
          stroke: ink,
          'stroke-width': 8,
          'stroke-linecap': 'round',
        }),
      );
    }
    return box;
  }
  function outlet(box, site, out, x, y, text) {
    const lit = active(site, out);
    box.append(
      label(x, y - 9, text, 14, lit ? ink : quiet, lit ? 750 : 550),
      dot(x, y, 3.5, lit ? live : wire),
    );
  }
  const draw = shared ? drawShared : drawOrdinary;
  draw({
    svg,
    label,
    quiet,
    inlet,
    exit,
    cell,
    outlet,
    connect,
    active,
    cursor,
    cross,
    layout,
    count: bits.length,
  });
  const focused = el.querySelector('[data-diagram-bit]:focus')?.dataset.diagramBit;
  el.replaceChildren(svg);
  if (focused !== undefined)
    svg.querySelector('[data-diagram-bit="' + focused + '"]')?.focus({preventScroll: true});
  return true;
}

// Both directions take the same pair of bit cells. The wire destination
// selects a terminal, a link down to B or an outside return to A.
function drawOrdinary({inlet, exit, cell, outlet, connect, active, cursor, layout, count}) {
  const {loop, doneOnRight, limitLabel} = layout;
  const single = count === 1,
    entry = single ? 73 : 39;
  const done = doneOnRight ? 233 : 127,
    limit = 360 - done;
  for (let site = 0; site < count; site++) {
    const y = entry + 116 * site,
      h = single ? 88 : 75,
      bottom = y + h;
    const box = cell(site, 80, y, 200, h);
    inlet(180, y, 2 * site);
    for (const out of [0, 1]) {
      const x = out ? 233 : 127,
        side = out ? 305 : 55;
      outlet(box, site, out, x, bottom, out);
      connect(site, out, (dest) => {
        const start = `M${x} ${bottom}`;
        if (dest === 0) {
          const bend = single ? 207 : site ? 258 : 138;
          const top = entry - 20,
            corner = side + (out ? -32 : 32);
          return `${start} C${x} ${bend} ${side} ${bend} ${side} ${bottom - 3}
            V${entry + 12} Q${side} ${top} ${corner} ${top} H180`;
        }
        if (dest === 2) return `${start} C${x} 133 180 117 180 135`;
        if (single && dest === -2) return `${start} V193`;
        if (single || ![-2, -3].includes(dest)) return null;
        const target = dest === -2 ? done : limit;
        if (site) return `${start} L${target} 248`;
        return `${start} C${x} 141 ${side} 110 ${side} 160 V204 Q${side} 248 ${target} 248`;
      });
      if (single && !loop) exit(x, 193, out ? 'Right · 1' : 'Left · 0', active(site, out));
    }
  }
  if (!single && !loop) {
    exit(done, 248, 'Done', cursor === -2);
    exit(limit, 248, limitLabel, cursor === -3);
  }
}
