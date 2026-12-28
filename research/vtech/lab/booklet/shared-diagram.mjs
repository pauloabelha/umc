// The two entrances operate on one store. Name the feedback destinations
// under their outlets so that the three return edges never cross the labels.
export function drawShared(el, make, run, bits, cursor, cross) {
  const pose = 1 - bits[0];
  const names = ['Branch', 'Blind'];
  const inlet = cross ? (cross.entrance === 'S' ? 0 : 1) : cursor;
  const ink = '#274a40',
    quiet = '#63786d',
    live = '#d94917',
    wire = '#9daea2';
  const svg = make('svg', {
    viewBox: '0 0 360 247',
    role: 'group',
    'aria-label':
      'Shared bit ' + pose + '. Branch and Blind both flip it. Each outlet names its next inlet.',
  });
  const label = (x, y, copy, size, color = ink, weight = 550) =>
    make(
      'text',
      {
        x,
        y,
        fill: color,
        'font-size': size,
        'font-weight': weight,
        'text-anchor': 'middle',
        'pointer-events': 'none',
      },
      copy,
    );
  function lead(x, y, end, active) {
    const stroke = active ? live : wire;
    svg.append(
      make('path', {d: 'M' + x + ' ' + y + ' V' + end, stroke, 'stroke-width': active ? 4 : 2.5}),
      make('path', {d: 'M' + (x - 5) + ' ' + (end - 7) + ' l5 9 5 -9 Z', fill: stroke}),
    );
  }
  for (const [i, x] of [104, 256].entries()) {
    const arm = make('g', {'data-inlet': i});
    arm.append(
      label(x, 23, names[i], 16, i === inlet ? live : ink, 700),
      label(x, 41, i ? 'Fixed exit' : 'Read the flip', 12, quiet),
    );
    svg.append(arm);
    lead(x, 49, 78, i === inlet);
  }
  const box = make('g', {
    role: 'button',
    tabindex: 0,
    'aria-label': 'Toggle initial bit',
    'data-diagram-bit': 0,
  });
  box.append(
    make('rect', {x: 28, y: 80, width: 304, height: 61, rx: 10, fill: '#e1ebe2', stroke: '#9daf9e'}),
    label(138, 116, 'Stored bit', 16),
    make('circle', {cx: 210, cy: 110.5, r: 22, fill: ink}),
    label(210, 119, String(pose), 25, '#fff', 700),
  );
  const edit = () => el.dispatchEvent(new CustomEvent('edit-diagram-input', {detail: 0, bubbles: true}));
  box.onclick = edit;
  box.onkeydown = (e) => {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      edit();
    }
  };
  svg.append(box);
  for (const [i, x] of [62, 160, 283].entries()) {
    const next = run.n.wire[i],
      active = cross?.out === i;
    if (!names[next]) throw Error('Unknown shared destination ' + next);
    lead(x, 141, 180, active);
    const outlet = make('g', {'data-out': i, 'data-next': next, 'data-active': active});
    outlet.append(
      label(x, 202, ['0', '1', 'Blind exit'][i], 17, active ? live : ink, 750),
      label(x, 223, '→ ' + names[next], 13, active ? live : quiet),
    );
    svg.append(outlet);
  }
  el.replaceChildren(svg);
  return true;
}
