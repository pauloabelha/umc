import {mountView} from './mount-view.mjs';
import {describe} from './library/index.mjs';
import {simpleExperiment} from './loop/simple.mjs';
import {git} from './references.mjs';
import {transitionRows} from './library/table.mjs';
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
  const header = add(tab, 'tr');
  keys.forEach((k) => add(header, 'th', k));
  for (const row of rows) {
    const tr = add(tab, 'tr');
    row.forEach((x) => add(tr, 'td', x));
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

export function bindContract(id, run, navigate) {
  const box = document.getElementById('component-book'),
    root = document.getElementById('component-contract');
  box.open = false;
  root.replaceChildren();
  box.ontoggle = async () => {
    if (!box.open || root.childElementCount) return;
    if (id === 'direct-shared') {
      const active = box.ontoggle;
      add(root, 'p', 'Reading installed parts…');
      const [{createPoweredRoomPhysics}, {poweredRoom}] = await Promise.all([
        import('./shared-physics/room.mjs'),
        import('./library/powered.mjs'),
      ]);
      if (active !== box.ontoggle) return;
      const rig = await createPoweredRoomPhysics({bit: run.input[0]});
      try {
        if (active === box.ontoggle) render([poweredRoom(run.input[0], rig.routes)]);
      } finally {
        rig.dispose();
      }
    } else render([describe(run, id, id === 'simple-loop' ? simpleExperiment() : undefined)]);
  };
  function render(stack) {
    root.replaceChildren();
    const node = stack.at(-1),
      children = node.children;
    const path = add(root, 'div', '', 'bar');
    for (const [i, part] of stack.entries()) {
      if (part !== node) action(path, part.id + ' ›', () => render(stack.slice(0, i + 1)));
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
    const dl = add(root, 'dl');
    function row(k, v) {
      if (v) {
        add(dl, 'dt', k);
        add(dl, 'dd', v);
      }
    }
    row('Inlets', node.inputs.join(', ') || 'None');
    row('Outlets', node.outputs.join(', ') || 'None');
    row('Marbles', 'B · normal and C · control. Each port carries a collection of identified marbles.');
    row('State', node.state);
    row('Transition', node.transition);
    if (node.kind === 'Shared bit')
      row(
        'Ready',
        'B is back in the barrel and both phase levers have returned to 1. A control exit alone is insufficient.',
      );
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
    const large =
      node.lessonId &&
      !node.lessonId.startsWith('direct-') &&
      !['simple-loop', 'merge', 'barrel', 'magnetic'].includes(node.lessonId);
    if (children.length && !large) {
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
    row(
      'Mounting',
      'Each raised mounting point needs one colored 1 × 1 × 1 cube per level down to the base. Stock placement open.',
    );
    row('Limits', node.limits);
    if (node.kind === 'M-08 Bit') mountView(root, node);
    const rows = transitionRows(node);
    if (rows.length) {
      add(root, 'h3', 'Transition table');
      add(
        root,
        'p',
        node.lessonId === 'simple-loop'
          ? 'One marble is loaded at the wheel. ↺ marks a complete lap.'
          : (rows.every((r) => r[1].endsWith('· C'))
              ? 'Requests use C. Each room starts with its own B. '
              : '') + 'Each round advances the active marbles by one leaf.',
        'caption',
      );
      table(root, ['Before', 'Inlet', 'Outlet', 'After', 'Rounds'], rows);
    }
    if (children.length) {
      add(root, 'h3', 'Components · ' + children.length);
      page(root, children, (host, parts) => {
        const links = add(host, 'div', '', 'links');
        for (const p of parts) action(links, p.id + ' · ' + p.kind, () => render([...stack, p]));
      });
      add(root, 'h3', 'Connections · ' + node.wires.length);
      page(root, node.wires, (host, links) =>
        table(
          host,
          ['From', 'To'],
          links.map((w) => [w.from, w.to]),
        ),
      );
    }
  }
}
