import {componentRun} from './component-run.mjs';
import {componentFigure} from './component-figure.mjs';
import {transitionCases} from './library/table.mjs';
import {git} from './references.mjs';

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
function table(parent, keys, rows, select) {
  if (!rows.length) return;
  const tab = add(add(parent, 'div', '', 'scroll'), 'table');
  const header = add(add(tab, 'thead'), 'tr');
  const body = add(tab, 'tbody');
  keys.forEach((k) => add(header, 'th', k));
  for (const [index, row] of rows.entries()) {
    const tr = add(body, 'tr');
    if (select) {
      tr.tabIndex = 0;
      tr.onclick = () => select(index);
      tr.onkeydown = (e) => {
        if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          tr.click();
        }
      };
    }
    row.forEach((x, i) => (add(tr, 'td', x).dataset.field = keys[i]));
  }
  return body;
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

function structure(host, stack, select, navigate, info) {
  const node = stack.at(-1);
  const path = add(host, 'nav', '', 'bar');
  path.setAttribute('aria-label', 'Component path');
  for (const [i, part] of stack.entries()) {
    if (part !== node) action(path, part.id + ' ›', () => select(stack.slice(0, i + 1)));
    else add(path, 'strong', part.id + ' · ' + part.kind);
  }
  if (navigate && node.lessonId && node.lessonId !== stack[0].lessonId)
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
  for (const [label, text] of info.facts ?? []) row(label, text);
  row('Limits', node.limits);
  info.mount?.(host, node);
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
    error ? (exits.length ? port(exits) + ' · ' : '') + error : port(exits),
    exits.map(name).join(' + ') || (error ? '–' : '∅'),
    occupied.join('\n') || '–',
    error ? '–' : (lap ? '↺ ' : '') + rounds,
  ];
}

function semantics(host, node, info, example, runs) {
  const load = info.load;
  const support = !load && !node.inputs.length && !node.outputs.length;
  const bar = add(host, 'div', '', 'bar');
  add(bar, 'h3', 'Transition function');
  const sample = add(host, 'div', '', 'case-study');
  const row = ports(host, node);
  if (!support) row('Marbles', 'B · normal, C · control. Every port accepts both.');
  if (info.control)
    row(
      'Protocol',
      'Only one C at a time may request an operation. Each room keeps a B helper. External B and simultaneous arrivals are probes outside this protocol.',
    );
  row('State', node.state);
  row('Transition', node.transition || (support ? 'An empty round leaves the support unchanged.' : ''));
  row('Ready', info.readiness);
  const target = add(host, 'div');
  function show(mode) {
    for (const b of bar.querySelectorAll('button'))
      b.setAttribute('aria-pressed', String((b.dataset.mode ?? b.dataset.action) === mode));
    target.replaceChildren();
    if (mode === 'live') {
      if (!runs.has(node)) runs.set(node, componentRun(node, info, example));
      sample.replaceChildren(runs.get(node));
      return;
    }
    const cases = transitionCases(node, mode);
    const note = [];
    if (info.horizon) note.push(info.horizon);
    if (cases.some((r) => r.lap)) note.push('↺ marks the first return to the intake.');
    if (mode === 'together') {
      note.push('+ groups marbles by port.');
      if (cases.some((r) => r.schedule)) note.push('→ specifies contact order.');
    }
    note.push('∅ means empty.');
    add(target, 'p', note.join(' '), 'caption');
    if (!cases.length) {
      sample.replaceChildren(componentFigure(node));
      return;
    }
    let index;
    const body = table(
      target,
      ['Inlet', 'Marble', 'Before', 'Outlet', 'Emitted', 'Retained', 'Rounds'],
      cases.map(displayCase),
      choose,
    );
    function choose(i) {
      index = (i + cases.length) % cases.length;
      for (const r of body.rows) r.removeAttribute('aria-current');
      body.rows[index].setAttribute('aria-current', 'true');
      const record = cases[index];
      sample.replaceChildren(componentFigure(node, record));
      if (cases.length > 1) {
        const controls = add(sample, 'div', '', 'case-picker');
        for (const advance of [-1, 1]) {
          const b = action(controls, advance < 0 ? '‹' : '›', () => {
            choose(index + advance);
            sample.querySelectorAll('button')[advance < 0 ? 0 : 1].focus({preventScroll: true});
          });
          b.setAttribute('aria-label', advance < 0 ? 'Previous transition' : 'Next transition');
          if (advance < 0) add(controls, 'span', index + 1 + ' / ' + cases.length);
        }
      }
    }
    const valid = (r) =>
      !r.error && (!info.control || r.arrivals.every((a) => a.token.material === 'C'));
    const matches = (r) =>
      valid(r) &&
      (!example.material || r.arrivals.some((a) => a.token.material === example.material)) &&
      (example.word == null || parseInt(r.before, 2) === example.word) &&
      (!example.inlet || r.arrivals.some((a) => a.port === example.inlet));
    const selected = cases.findIndex(matches);
    choose(selected === -1 ? Math.max(0, cases.findIndex(valid)) : selected);
  }
  if (load || node.inputs.length) {
    const modes = [['single', load || 'Single']];
    if (!load) modes.push(['together', 'Simultaneous']);
    modes.push(['idle', 'Empty']);
    for (const [mode, label] of modes) action(bar, label, () => show(mode)).dataset.mode = mode;
  }
  if (!support) action(bar, 'Live', () => show('live')).dataset.action = 'live';
  show(support ? 'idle' : 'single');
}

// The same two panels inspect a whole installation or any of its children.
// A kit can contribute measurements, but drawing a component needs no kit.
export function bindContract(root, {navigate, resolve, describe = () => ({}), example = {}} = {}) {
  const book = document.getElementById('component-book');
  const rules = document.getElementById('component-semantics');
  const runs = new WeakMap();
  let stack = [root],
    loading;
  function select(next) {
    stack = next;
    const node = stack.at(-1);
    book.querySelector('summary span').textContent = node.children.length ? 'Composite' : 'Leaf';
    rules.querySelector('summary span').textContent = node.id + ' · ' + node.kind;
    for (const box of [book, rules]) {
      box.lastElementChild.replaceChildren();
      if (box.open) render(box);
    }
    if (book.open) book.querySelector('summary').focus({preventScroll: true});
  }
  async function render(box) {
    const host = box.lastElementChild;
    if (!box.open || host.childElementCount) return;
    if (resolve && stack[0] === root) {
      add(host, 'p', 'Reading installed parts…');
      const installed = await (loading ??= resolve());
      if (book.ontoggle !== toggle || !host.isConnected) return;
      if (stack[0] === root) stack = [installed];
      host.replaceChildren();
    }
    const node = stack.at(-1);
    host.dataset.node = node.id;
    if (box === book) structure(host, stack, select, navigate, describe(node));
    else semantics(host, node, describe(node), stack.length === 1 ? example : {}, runs);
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
