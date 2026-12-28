import {bindOptimizer} from './optimization.mjs';
import {bindContract} from './component-page.mjs';
import {roomBench} from './room-bench.mjs';
import {decjzInventory} from './decjz-contract.mjs';
import {sharedRoomInventory} from './shared-room-contract.mjs';
import {createMechanismView} from './mechanisms/view.mjs';
import {bench, ordinaryView} from './bench.mjs';
import {references, physicalGap} from './references.mjs';
import {renderInputEditor, editInput} from './input-editor.mjs';
import {drawDirectDiagram} from './diagram.mjs';
import {content, mechanismText} from './reader-content.mjs';
import {upperTraces, decodedState} from './reader-model.mjs';
const $ = (id) => document.getElementById(id);
const sequence = [
  'direct-bit',
  'simple-loop',
  'direct-loop',
  'direct-counter',
  'direct-inc',
  'direct-dec',
  'direct-problem',
  'merge',
  'barrel',
  'magnetic',
  'direct-shared',
  'direct-decjz',
  'direct-bidirectional',
  'direct-fixed-counter',
  'bit',
  'loop',
  'not',
  'and',
  'or',
  'nand',
  'if',
  'adder',
  'jump',
  'inc',
  'dec',
  'decjz',
];
let stockView = null,
  physicsView = null,
  transport = null;
function clearPhysicsView() {
  transport?.dispose();
  transport = null;
  if (physicsView) {
    physicsView.dispose();
    physicsView = null;
  }
}
function clearStockView() {
  if (stockView) {
    stockView.dispose();
    stockView = null;
  }
  $('m08-view').hidden = true;
}
let current,
  traces,
  mode = 'umc',
  cursor = 0,
  component = null,
  snapshot = null,
  show3d = false;
const roomLayout = $('room-layout');
roomLayout.onchange = () => $('input').dispatchEvent(new Event('change'));
let timer;
function pauseTrace() {
  clearTimeout(timer);
  timer = null;
  $('upper-play').textContent = 'Play';
}
const stopAll = () => {
  pauseTrace();
  window.__booklet.pause();
};
const text = (id, value) => {
  $(id).textContent = value;
};
const tab = (id) => document.querySelector('[data-id="' + id + '"]');
function navigate(id) {
  if (mechanismText[id] || id === 'simple-loop') openPage(id);
  else tab(id)?.click();
}
function updateNavigation() {
  const i = sequence.indexOf(current);
  $('prev-lesson').disabled = i <= 0;
  $('next-lesson').disabled = i === sequence.length - 1;
}
function selectChapter(run, chapter = window.__booklet.chapter) {
  openPage(chapter.id, run);
}
function openPage(id, run = null) {
  stopAll();
  const device = !!mechanismText[id],
    simple = id === 'simple-loop',
    chapter = run?.lesson;
  if (current !== id)
    mode = device
      ? 'native'
      : simple ||
          (['bit', 'loop', 'counter', 'inc', 'dec'].includes(chapter?.direct) && id !== 'direct-problem')
        ? 'physics'
        : 'umc';
  clearPhysicsView();
  clearStockView();
  current = id;
  component = run ? null : id;
  show3d = false;
  $('chapter-picker').value = id;
  $('mechanism').hidden = !device;
  $('load-loop').hidden = !simple;
  document.querySelector('.input-panel').hidden = !run;
  for (const b of document.querySelectorAll('[data-mechanism],[data-id]'))
    b.setAttribute('aria-pressed', String((b.dataset.mechanism ?? b.dataset.id) === id));
  if (!run) history.replaceState(null, '', (device ? '?mechanism=' : '?lesson=') + id);
  const [k, title, idea, predict, failure] = mechanismText[id] ?? content[id];
  text('chapter-kicker', k);
  text('chapter-title', title);
  text(
    'chapter-idea',
    id === 'direct-bit'
      ? 'One M-08 rocker stores a bit. Each marble flips it.'
      : idea.split(/(?<=\. )/)[0],
  );
  text('full-explanation', idea);
  text('chapter-predict', id === 'direct-bit' ? 'Choose 0 or 1. Drop a marble.' : predict);
  text('chapter-failure', failure);
  traces = run ? upperTraces(run) : {};
  cursor = 0;
  snapshot = run ? {run, bits: run.n.initial, cursor: run.n.entry, cross: null} : null;
  roomLayout.hidden = id !== 'direct-shared';
  if (!roomLayout.hidden) {
    if (roomLayout.value === 'compact')
      text(
        'chapter-predict',
        'Place B once. Try Blind twice, then Branch twice. Inspect the returning marble after each flip.',
      );
    const url = new URL(location.href);
    url.searchParams.set('returns', roomLayout.value);
    history.replaceState(null, '', url);
  }
  references(id, run);
  bindContract(id, run, navigate, bindOptimizer, roomLayout.value);
  if (run) renderInputEditor($('input-editor'), chapter, run.input, chooseInput);
  if (device) physicsView = createMechanismView(id);
  for (const key of ['source', 'isa', 'umc'])
    document.querySelector('[data-layer=' + key + ']').hidden = key === 'umc' ? !run : !traces[key];
  if ((mode === 'source' || mode === 'isa') && !traces[mode]) mode = 'native';
  setLayer(mode);
  updateNavigation();
}
$('load-material').onchange = () => openPage('simple-loop');
function chooseInput(index) {
  if (index < 0 || index === +$('input').value) return;
  $('input').value = String(index);
  $('input').dispatchEvent(new Event('change'));
}
$('direct-diagram').addEventListener('edit-diagram-input', (e) => {
  const chapter = window.__booklet.chapter,
    input = window.__booklet.run.input;
  chooseInput(editInput(chapter, input, 0, input[0] ^ (1 << e.detail)));
});

function setLayer(next, inspect = false) {
  stopAll();
  mode = next;
  document.body.dataset.executionLayer = mode;
  if (mode !== 'physics') physicsView?.pause?.();
  const powered = current === 'direct-shared' && mode === 'native' && !inspect;
  $('inspect-room').hidden = !powered;
  const hasReturn =
    powered || (['simple-loop', 'direct-loop', 'direct-counter'].includes(current) && mode === 'native');
  if (!hasReturn) transport?.pause();
  $('transport').hidden = !hasReturn;
  if (hasReturn && !transport)
    transport = powered
      ? roomBench($('transport'), window.__booklet.run.input[0], true, roomLayout.value)
      : bench(
          $('transport'),
          current === 'simple-loop' ? 'simple-loop' : window.__booklet.chapter.direct,
          current === 'simple-loop' ? $('load-material').value : window.__booklet.run.input[0],
          'semantic',
        );
  for (const b of $('layer-switch').querySelectorAll('button'))
    b.setAttribute('aria-pressed', String(b.dataset.layer === mode));
  const upper = mode === 'source' || mode === 'isa';
  $('upper-window').hidden = !upper;
  $('lower-window').hidden = upper || mode === 'physics' || hasReturn;
  $('physics-note').hidden = mode !== 'physics';
  if (component) {
    document.body.dataset.m08 = 'false';
    document.body.dataset.simpleBit = 'false';
    $('lower-window').hidden = true;
    const simple = component === 'simple-loop',
      physical = mode === 'physics';
    $('physics-note').hidden = !simple || !physical;
    if (simple) {
      if (physical && !physicsView)
        physicsView = bench($('physical-scope'), 'simple-loop', $('load-material').value);
    } else physicsView.show(physical);
    text('mode-badge', physical ? 'Candidate physics' : 'Leaf transitions');
    text(
      'layer-note',
      physical
        ? 'Gravity, contacts and moving mechanisms. Stock dimensions remain unverified.'
        : 'A step executes a local component transition.',
    );
    return;
  }
  const ordinary = window.__booklet.run.net.kind === 'ordinary-rockers';
  $('room-section').hidden = mode !== 'native' || ordinary;
  syncDiagram();
  document.body.dataset.simpleBit = String(
    window.__booklet.chapter.id === 'direct-bit' &&
      (mode === 'umc' || mode === 'native') &&
      window.__booklet.construction === 'direct',
  );
  $('cross').textContent = document.body.dataset.simpleBit === 'true' ? 'Drop marble' : 'Next crossing';
  $('visuals').dataset.nativeView = String(mode === 'native');
  $('step').hidden = mode === 'umc' || ordinary;
  $('schedule').closest('label').hidden = mode === 'umc' || ordinary;
  text(
    'mode-badge',
    mode === 'native' && window.__booklet.chapter.id === 'direct-bit' && ordinary
      ? 'M-08 · semantic'
      : mode === 'physics'
        ? ordinary
          ? current === 'direct-loop'
            ? 'One-Bit Loop · candidate physics'
            : current === 'direct-counter'
              ? 'Counter · candidate physics'
              : 'M-08 · physics model'
          : current === 'direct-shared'
            ? 'Candidate physics'
            : 'Assembly open'
        : hasReturn
          ? 'Port by port'
          : upper
            ? 'Interpreter'
            : mode === 'umc'
              ? 'Logical model'
              : ordinary
                ? window.__booklet.run.net.topology.parts.length +
                  ' seesaw' +
                  (window.__booklet.run.net.topology.parts.length === 1 ? '' : 's')
                : 'Shared-switch model',
  );
  text(
    'layer-note',
    {
      source:
        'The source interpreter executes MarbleC independently. Its final encoded state is checked against the Marbly execution.',
      isa: 'The Marbly ISA interpreter executes the actual compiled instruction listing. The lower traversal compares every completed instruction boundary.',
      umc: 'One click advances one actual UMC crossing. The independent native model is checked at every crossing; no physics is invoked.',
      native: powered
        ? 'Blind uses the powered returns. Branch goes straight to D. Both retain the same B.'
        : hasReturn
          ? 'Follow one B marble through the rocker and the powered return. Time is measured in discrete steps.'
          : ordinary
            ? 'One rocker per bit. One inlet, two exits. No helper or shared-switch protocol. Each marker is a discrete contact.'
            : 'Shared-switch contacts and pending helper state. The UMC crossing is independently checked.',
      physics:
        current === 'direct-counter'
          ? 'One marble climbs three lifts on the short branch or five after a carry. The high rocker and the returns share one gravity simulation.'
          : current === 'direct-loop'
            ? 'The two arms meet before a single powered wheel. Gravity carries the marble back over a one-level drop. The Y guide, rim, supports and wheel are experimental.'
            : ordinary && window.__booklet.chapter.id === 'direct-bit'
              ? 'Rapier rigid-body model, unmeasured M-08 geometry. Gravity and collisions determine each outlet and retained hinge pose.'
              : ['direct-inc', 'direct-dec'].includes(window.__booklet.chapter.id) && ordinary
                ? 'Two M-08 rockers, one marble, one world. The carry or borrow handoff is physical; the geometry is a candidate, not measured stock.'
                : current === 'direct-shared'
                  ? 'A physical B waits in the barrel. Each request sends one C. Tracks, friction and fields are experimental.'
                  : 'This board has no qualified continuous physical backend.',
    }[mode],
  );
  if (upper) {
    cursor = 0;
    renderUpper();
  } else if (mode !== 'physics') window.__booklet.refresh();
  if (mode === 'physics' && !physicsView) renderPhysicsScope();
}
function renderPhysicsScope() {
  const root = $('physical-scope');
  root.replaceChildren();
  const chapter = window.__booklet.chapter;
  if (['bit', 'loop', 'counter', 'inc', 'dec'].includes(chapter.direct)) {
    physicsView = bench(root, chapter.direct, window.__booklet.run.input[0]);
    document.body.dataset.m08 = 'true';
    return;
  }
  const p = document.createElement('p');
  if (
    ['direct-shared', 'direct-decjz'].includes(chapter.id) &&
    window.__booklet.construction === 'direct'
  ) {
    const isDecjz = chapter.id === 'direct-decjz',
      i = isDecjz ? decjzInventory : sharedRoomInventory;
    if (isDecjz) {
      p.textContent = 'No connected physics assembly yet. The fixed semantic circuit needs these parts.';
      root.append(p);
    } else physicsView = roomBench(root, window.__booklet.run.input[0], false, roomLayout.value);
    const parts = document.createElement('div');
    parts.className = 'shared-physical-parts';
    for (const [label, id] of [
      [i.rockers + ' × M-08 rocker', 'direct-bit'],
      [i.barrels + ' × M-18 barrel', 'barrel'],
      [i.sorters + ' × M-56 sorter', 'magnetic'],
      [i.merges + ' × merge', 'merge'],
    ]) {
      const b = document.createElement('button');
      b.textContent = label;
      b.onclick = () => navigate(id);
      parts.append(b);
    }
    root.append(parts);
    const note = document.createElement('p');
    note.className = 'caption';
    note.textContent =
      (isDecjz
        ? i.rooms +
          ' shared bits · ' +
          i.internalRoomRoutes +
          ' room routes · ' +
          i.boardConnections +
          ' board wires.'
        : i.connections + ' actual semantic connections.') +
      ' Stock port fit, repeated discharge and magnetic handoff remain open.';
    const b = document.createElement('button');
    b.textContent = 'Inspect fixed wiring';
    b.onclick = () => setLayer('native', true);
    if (isDecjz) {
      const shared = document.createElement('button');
      shared.textContent = 'Inspect one shared bit';
      shared.onclick = () => navigate('direct-shared');
      root.append(shared);
    }
    root.append(note, b);
    return;
  }
  physicalGap(root, window.__booklet.run, navigate, () => setLayer('native'));
}
function syncDiagram() {
  if (!snapshot || component) return;
  const ordinary = snapshot.run.net.kind === 'ordinary-rockers';
  const small =
    (mode === 'umc' || (mode === 'native' && ordinary)) &&
    snapshot.run.lesson.direct &&
    snapshot.bits.length <= 2;
  if (ordinary) show3d = false;
  const stock = mode === 'native' && ordinary && !['direct-loop', 'direct-counter'].includes(current);
  document.body.dataset.m08 = String(stock || ((mode === 'physics' || mode === 'native') && ordinary));
  if (stock) {
    $('m08-view').hidden = false;
    if (!stockView) stockView = ordinaryView($('m08-view'), snapshot.run.net.assembly);
    stockView.update(snapshot.bits, snapshot.cursor, snapshot.cross);
  } else clearStockView();
  $('direct-diagram').hidden = stock || !small || show3d;
  $('show-schematic').hidden = !small || ordinary;
  $('graph-controls').hidden = small && !show3d;
  text('show-schematic', show3d ? 'Return to 2D wiring' : 'Inspect 3D wiring ↗');
  if (small && !show3d && !stock && mode === 'umc')
    drawDirectDiagram($('direct-diagram'), snapshot.run, snapshot.bits, snapshot.cursor, snapshot.cross);
}
$('inspect-room').onclick = () => setLayer('native', true);
$('show-schematic').onclick = () => {
  show3d = !show3d;
  syncDiagram();
  if (show3d) $('overview').click();
};
window.addEventListener('booklet-render', (e) => {
  snapshot = e.detail;
  syncDiagram();
});
function renderUpper() {
  const source = mode === 'source',
    rows = source ? traces.source : traces.isa,
    row = rows[cursor],
    run = window.__booklet.run;
  const code = source ? run.m.source.split('\n') : run.m.assembly.split('\n');
  const box = $('upper-code');
  box.replaceChildren();
  let pos = 0;
  for (const line of code) {
    const el = document.createElement('div');
    el.textContent = line;
    if (source && row.span && pos < row.span.end && pos + line.length > row.span.start)
      el.className = 'active-line';
    if (!source && row.instruction === line) el.className = 'active-line';
    box.append(el);
    pos += line.length + 1;
  }
  const state = source ? row.state : decodedState(run, row.data);
  text(
    'upper-state',
    Object.entries(state)
      .map(([key, value]) => key + ' = ' + value)
      .join(' · ') || 'data = ' + row.data,
  );
  text(
    'upper-event',
    source
      ? row.statement + (row.detail ? ' · ' + row.detail : '')
      : row.instruction + ' → ' + (row.halt ? 'HALT' : 'PC ' + row.pc),
  );
  text(
    'upper-progress',
    (run.m.retained ? 'Body restarted with retained data · ' : '') +
      cursor +
      ' / ' +
      (rows.length - 1) +
      ' executed events',
  );
  if (cursor === rows.length - 1) pauseTrace();
  $('upper-play').disabled = $('upper-step').disabled = cursor === rows.length - 1;
  $('upper-run').disabled = cursor === rows.length - 1;
  $('upper-log').replaceChildren(
    ...rows.slice(0, cursor + 1).map((e, i) => {
      const li = document.createElement('li');
      const values = source ? e.state : decodedState(run, e.data);
      li.textContent =
        i +
        ' · ' +
        (source ? e.statement + (e.detail ? ' ' + e.detail : '') : e.instruction) +
        ' · ' +
        JSON.stringify(values);
      return li;
    }),
  );
}
for (const button of $('layer-switch').querySelectorAll('button'))
  button.onclick = () => setLayer(button.dataset.layer);
function playTrace() {
  $('upper-play').textContent = 'Pause';
  timer = setTimeout(
    () => {
      cursor++;
      renderUpper();
      if (timer) playTrace();
    },
    1000 / Number($('upper-speed').value),
  );
}
$('upper-play').onclick = () => (timer ? pauseTrace() : playTrace());
$('upper-step').onclick = () => {
  pauseTrace();
  cursor++;
  renderUpper();
};
$('upper-reset').onclick = () => {
  pauseTrace();
  cursor = 0;
  renderUpper();
};
$('upper-run').onclick = () => {
  cursor = (mode === 'source' ? traces.source : traces.isa).length - 1;
  renderUpper();
};
$('prev-lesson').onclick = () => navigate(sequence[sequence.indexOf(current) - 1]);
$('next-lesson').onclick = () => navigate(sequence[sequence.indexOf(current) + 1]);
const simpleTab = document.createElement('button');
simpleTab.dataset.id = 'simple-loop';
simpleTab.textContent = 'Loop';
simpleTab.onclick = () => navigate('simple-loop');
$('direct-tabs').append(simpleTab);
tab('direct-bit').textContent = 'Bit';
tab('direct-loop').textContent = 'One-Bit Loop';
for (const b of document.querySelectorAll('[data-mechanism]'))
  b.onclick = () => navigate(b.dataset.mechanism);
for (const id of sequence.slice(0, 14)) {
  const node = tab(id) ?? document.querySelector('[data-mechanism="' + id + '"]');
  if (node) $('direct-tabs').append(node);
}
document.querySelector('.mechanism-nav').hidden = true;
const labels = {
  'direct-problem': 'Why DECJZ needs a repair',
  'direct-bit': 'Bit',
  'simple-loop': 'Loop',
  'direct-loop': 'One-Bit Loop',
  'direct-counter': 'Two-bit counter',
  'direct-inc': 'INC',
  'direct-dec': 'DEC',
  'direct-decjz': 'DECJZ',
  'direct-shared': 'Shared bit',
  'direct-bidirectional': 'Shared INC / DEC',
  'direct-fixed-counter': 'Shared INC / DECJZ',
  merge: 'Merge',
  barrel: 'Barrel',
  magnetic: 'Magnetic sorter',
};
const groups = ['Components · UMC and VTech', 'Programs · MarbleC to VTech'].map((label) => {
  const group = document.createElement('optgroup');
  group.label = label;
  return group;
});
for (const id of sequence) {
  const option = document.createElement('option');
  option.value = id;
  option.textContent = labels[id] ?? 'Program · ' + id.toUpperCase();
  groups[labels[id] ? 0 : 1].append(option);
}
$('chapter-picker').replaceChildren(...groups);
$('chapter-picker').onchange = (e) => navigate(e.target.value);
window.addEventListener('booklet-reset', (e) => selectChapter(e.detail.run, e.detail.chapter));
window.addEventListener('booklet-admitted', () => {
  traces = upperTraces(window.__booklet.run);
  cursor = 0;
});
selectChapter(window.__booklet.run);
const requested = window.__booklet.initialMechanism;
if (mechanismText[requested] || requested === 'simple-loop') navigate(requested);
