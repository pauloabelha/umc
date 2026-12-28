import {mountView} from './mount-view.mjs';
import {describe} from './library/index.mjs';
import {simpleExperiment} from './loop/simple.mjs';
import {git} from './references.mjs';
import {transitionCases, isProgram, controlOnly} from './library/table.mjs';
import {vtech, stockLevels} from './library/vtech.mjs';

function add(parent, tag, text = '', cls = '') {
  const n = Object.assign(document.createElement(tag), {textContent: text, className: cls});
  parent.append(n);
  return n;
}
function action(parent, name, fn) {
  const b = add(parent, 'button', name);
  b.onclick = fn;
  return b;
}
function table(parent, keys, rows) {
  if (!rows.length) return;
  const tab = add(add(parent, 'div', '', 'scroll'), 'table');
  const header = add(add(tab, 'thead'), 'tr');
  const body = add(tab, 'tbody');
  keys.forEach((k) => add(header, 'th', k));
  for (const row of rows) {
    const tr = add(body, 'tr');
    row.forEach((x, i) => (add(tr, 'td', x).dataset.field = keys[i]));
  }
}
function page(parent, list, render) {
  let offset = 0;
  const target = add(parent, 'div');
  function update() {
    target.replaceChildren();
    render(target, list.slice(offset, offset + 24));
    if (list.length > 24) {
      const row = add(target, 'div', '', 'bar');
      action(row, '←', () => {
        offset -= 24;
        update();
      }).disabled = !offset;
      add(row, 'span', offset + 1 + '–' + Math.min(offset + 24, list.length) + ' / ' + list.length);
      action(row, '→', () => {
        offset += 24;
        update();
      }).disabled = offset + 24 >= list.length;
    }
  }
  update();
}

function ports(host, node) {
  const dl = add(host, 'dl');
  function row(key, value) {
    if (!value) return;
    add(dl, 'dt', key);
    add(dl, 'dd', value);
  }
  row('Inlets', node.inputs.join(', ') || 'None');
  row('Outlets', node.outputs.join(', ') || 'None');
  return row;
}

function structure(host, stack, select, id, navigate) {
  const node = stack.at(-1);
  const path = add(host, 'nav', '', 'bar');
  path.setAttribute('aria-label', 'Component path');
  for (const [i, part] of stack.entries()) {
    if (part !== node) action(path, part.id + ' ›', () => select(stack.slice(0, i + 1)));
    else add(path, 'strong', part.id + ' · ' + part.kind);
  }
  if (node.lessonId && node.lessonId !== id)
    action(path, 'Open lesson ↗', () => navigate(node.lessonId));
  if (node.source)
    Object.assign(add(path, 'a', 'Definition ↗'), {
      href: git + node.source,
      target: '_blank',
      rel: 'noopener',
    });

  const row = ports(host, node);
  row('Role', node.label);
  row('Geometry', node.geometry);
  const spec = vtech.profile(node);
  if (spec) {
    const size = spec.size;
    row(
      'Grid',
      size
        ? [size[0], size[2], size[1]].join(' × ') + ' cubes · width × depth × height'
        : 'Envelope open',
    );
    if (spec.inletFace === 'up') row('Feed', 'Downward outlet in the cell directly above the inlet.');
    if (spec.proposedDrop)
      row('Drop', '−' + spec.proposedDrop + ' levels proposed. Measure port centres before wiring.');
    if (spec.rise) row('Lift', '+' + spec.rise + ' levels');
    row('Basis', spec.basis);
  }
  if (node.wires.length && !isProgram(node)) {
    const levels = stockLevels(node);
    row(
      'Grid wiring',
      levels.status === 'open'
        ? levels.open.length + ' unresolved height connections.'
        : levels.status === 'inconsistent'
          ? 'Height conflict'
          : 'Relative levels balance.',
    );
  }
  if (node.inputs.length || node.outputs.length)
    row('Mounting', 'One colored 1 × 1 × 1 cube per raised level under each mounting point.');
  row('Limits', node.limits);
  if (node.kind === 'M-08 Bit') mountView(host, node);
  if (!node.children.length) return;

  add(host, 'h3', 'Components · ' + node.children.length);
  page(host, node.children, (target, parts) => {
    const links = add(target, 'div', '', 'links');
    for (const p of parts) {
      const child = action(links, p.id + ' · ' + p.kind, () => select([...stack, p]));
      child.dataset.child = p.id;
      add(child, 'small', p.children.length ? 'Composite' : 'Leaf');
    }
  });
  add(host, 'h3', 'Connections · ' + node.wires.length);
  page(host, node.wires, (target, links) =>
    table(
      target,
      ['From', 'To'],
      links.map((w) => [w.from, w.to]),
    ),
  );
}

// A repeated letter denotes two different marbles. Keep their subscripts
// through a scheduled contact even when they take different exits.
function displayCase({before, arrivals, exits, schedule, error, after, rounds, lap, pending = []}) {
  const ordered = schedule ? schedule.map((id) => arrivals.find((a) => a.token.id === id)) : arrivals;
  const name = ({token}) => {
    const matches = arrivals.filter((a) => a.token.material === token.material);
    const index = matches.findIndex((a) => a.token.id === token.id);
    return (
      token.material + (matches.length > 1 && index !== -1 ? String.fromCodePoint(0x2081 + index) : '')
    );
  };
  const port = (group) => [...new Set(group.map((a) => a.port))].join(' + ') || '∅';
  const occupied = pending.map(
    ([p, tokens]) => p + ' · ' + tokens.map((token) => name({token})).join(' + '),
  );
  if (after && (after !== '–' || !occupied.length)) occupied.unshift(after);
  return [
    port(ordered),
    ordered.map(name).join(schedule ? ' → ' : ' + ') || '∅',
    before,
    error || port(exits),
    error ? '–' : exits.map(name).join(' + ') || '∅',
    occupied.join('\n') || '–',
    error ? '–' : (lap ? '↺ ' : '') + rounds,
  ];
}

function semantics(host, node) {
  const row = ports(host, node);
  const simple = node.lessonId === 'simple-loop';
  const support = !simple && !node.inputs.length && !node.outputs.length;
  if (!support) row('Marbles', 'B · normal, C · control. Every port accepts both.');
  if (controlOnly(node))
    row(
      'Protocol',
      'Only one C at a time may request an operation. Each room keeps a B helper. External B and simultaneous arrivals are probes outside this protocol.',
    );
  row('State', node.state);
  row('Transition', support ? 'An empty round leaves the support unchanged.' : node.transition);
  if (node.kind === 'Shared bit')
    row('Ready', 'B is back in the barrel and both phase levers have returned to 1.');
  const bar = add(host, 'div', '', 'bar');
  add(bar, 'h3', 'Transition function');
  const target = add(host, 'div');
  function show(mode) {
    for (const b of bar.querySelectorAll('button'))
      b.setAttribute('aria-pressed', String(b.dataset.mode === mode));
    target.replaceChildren();
    const cases = transitionCases(node, mode);
    const note = [];
    if (simple && mode === 'single') note.push('One marble starts at the wheel.');
    if (isProgram(node))
      note.push('First round from the loaded program. The retained state shows occupied sockets.');
    if (cases.some((r) => r.lap)) note.push('↺ marks the first return to the intake.');
    if (mode === 'together') {
      note.push('+ means simultaneous arrival.');
      if (cases.some((r) => r.schedule)) note.push('→ specifies contact order.');
    }
    note.push('∅ means empty.');
    add(target, 'p', note.join(' '), 'caption');
    table(
      target,
      ['Inlet', 'Marble', 'Before', 'Outlet', 'Emitted', 'Retained', 'Rounds'],
      cases.map(displayCase),
    );
  }
  if (simple) {
    action(bar, 'Load wheel', () => show('single')).dataset.mode = 'single';
    action(bar, 'Empty', () => show('idle')).dataset.mode = 'idle';
  } else if (node.inputs.length) {
    for (const [mode, label] of [
      ['single', 'Single'],
      ['together', 'Simultaneous'],
      ['idle', 'Empty'],
    ])
      action(bar, label, () => show(mode)).dataset.mode = mode;
  }
  show(support ? 'idle' : 'single');
}

async function installedRoom(bit, layout) {
  const [{installRoom}, {poweredRoom}] = await Promise.all([
    import('./room-installation.mjs'),
    import('./library/powered.mjs'),
  ]);
  const rig = await installRoom(bit, layout);
  try {
    return poweredRoom(bit, rig.routes);
  } finally {
    rig.dispose();
  }
}

export function bindContract(id, run, navigate, bindOptimizer, layout) {
  const book = document.getElementById('component-book');
  const rules = document.getElementById('component-semantics');
  const root = describe(run, id, id === 'simple-loop' ? simpleExperiment() : undefined);
  bindOptimizer?.(root, id);
  let stack = [root],
    loading;

  function select(next) {
    stack = next;
    const node = stack.at(-1);
    book.querySelector('summary span').textContent =
      isProgram(node) || node.children.length ? 'Composite' : 'Leaf';
    rules.querySelector('summary span').textContent = node.id + ' · ' + node.kind;
    for (const box of [book, rules]) {
      box.lastElementChild.replaceChildren();
      if (box.open) render(box);
    }
    if (book.open) book.querySelector('summary').focus();
  }

  async function render(box) {
    const host = box.lastElementChild;
    if (!box.open || host.childElementCount) return;
    if (id === 'direct-shared' && stack[0] === root) {
      add(host, 'p', 'Reading installed parts…');
      const installed = await (loading ??= installedRoom(run.input[0], layout));
      if (book.ontoggle !== toggle || !host.isConnected) return;
      stack = [installed];
      host.replaceChildren();
    }
    const node = stack.at(-1);
    host.dataset.node = node.id;
    if (box === book) structure(host, stack, select, id, navigate);
    else semantics(host, node);
  }

  function toggle(event) {
    render(event.currentTarget);
  }
  for (const box of [book, rules]) {
    box.open = false;
    box.ontoggle = toggle;
  }
  select(stack);
}
