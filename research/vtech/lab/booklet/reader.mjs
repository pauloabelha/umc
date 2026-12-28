import {playback} from './controls.mjs';
import {inputModel} from './run-presentation.mjs';
import {catalog, lessonFor} from './booklet.mjs';
import {bindOptimizer} from './optimization.mjs';
import {bindContract} from './component-page.mjs';
import {renderInputEditor, editInput} from './input-editor.mjs';
import {upperTraces, decodedState} from './reader-model.mjs';

const $ = (id) => document.getElementById(id);
const text = (id, value) => {
  $(id).textContent = value;
};
const sequence = [...catalog.keys()];
const controller = window.__booklet;
const options = new Map();
const sessions = new Map();
const layers = $('layer-switch').querySelectorAll('button');
const physics = $('layer-switch').querySelector('[data-layer=physics]');
let lesson, mode, active, snapshot, stockView, show3d, traces, cursors, timer;
function pauseTrace() {
  clearTimeout(timer);
  timer = null;
}
function pause() {
  pauseTrace();
  controller.pause();
  for (const session of sessions.values()) session.pause?.();
}
function navigate(id) {
  if (catalog.get(id).standalone) openPage(id);
  else controller.selectChapter(id);
}
function chooseInput(index) {
  if (index < 0 || index === +$('input').value) return;
  $('input').value = String(index);
  $('input').dispatchEvent(new Event('change'));
}
function configure(entry, run) {
  document.querySelector('.input-panel').hidden = !run;
  if (run)
    renderInputEditor($('input-editor'), inputModel(run.lesson), run.lesson, run.input, chooseInput);
  const host = $('lesson-option');
  host.replaceChildren();
  const spec = entry.option;
  host.hidden = !spec;
  if (!spec) return;
  const select = document.createElement('select');
  select.id = spec.id;
  select.setAttribute('aria-label', spec.label);
  const value = options.get(spec.id) ?? (spec.query && controller.initialParameters.get(spec.query));
  for (const [key, name] of spec.options) select.append(new Option(name, key, false, key === value));
  host.append(select);
  options.set(spec.id, select.value);
  if (spec.query) {
    const url = new URL(location.href);
    url.searchParams.set(spec.query, select.value);
    history.replaceState(null, '', url);
  }
  select.onchange = () => {
    options.set(spec.id, select.value);
    if (run) $('input').dispatchEvent(new Event('change'));
    else openPage(entry.id);
  };
  return select.value;
}

function openPage(id, run = null) {
  pause();
  for (const session of sessions.values()) session.dispose();
  sessions.clear();
  clearStockView();
  $('physical-scope').replaceChildren();
  $('model-scope').replaceChildren();
  for (const d of document.querySelectorAll('.chapter details[open]')) d.open = false;
  const entry = catalog.get(id);
  if (!run) history.replaceState(null, '', '?' + entry.query + '=' + encodeURIComponent(id));
  const same = lesson?.id === id;
  lesson = lessonFor(entry, run, configure(entry, run), run && controller.component);
  const {component, inspection, title, kicker, idea, prompt, failure, available} = lesson;
  const i = sequence.indexOf(id);
  $('prev-lesson').disabled = i === 0;
  $('next-lesson').disabled = i === sequence.length - 1;
  $('chapter-picker').value = id;
  text('chapter-kicker', kicker);
  text('chapter-title', title);
  document.title = title + ' · Universal Marble Computer';
  text('chapter-idea', idea.split(/(?<=\. )/)[0]);
  text('full-explanation', idea);
  text('chapter-predict', prompt);
  text('chapter-failure', failure);
  $('references').replaceChildren(
    ...lesson.references.map(({label, href, chapter}) => {
      const link = document.createElement('a');
      if (chapter) link.id = 'chapter';
      return Object.assign(link, {textContent: label, href, target: '_blank', rel: 'noopener'});
    }),
  );
  bindOptimizer(lesson.optimization);
  bindContract(component, {...inspection, navigate});
  show3d = false;
  snapshot = run ? {run, bits: run.n.initial, cursor: run.n.entry, cross: null} : null;
  cursors = {source: 0, isa: 0};
  traces = lesson.traces;
  for (const b of layers) {
    const state = available[b.dataset.layer];
    b.hidden = state === 'absent';
    b.dataset.availability = state;
  }
  const open = available.physics === 'open';
  physics.setAttribute(
    'aria-description',
    open ? 'Assembly open. Show missing connections.' : 'Experimental simulation',
  );
  text('physics-status', open ? 'Open' : '');
  $('close-gap').hidden = !open;
  if (open) {
    physics.setAttribute('aria-controls', 'physics-note');
    lesson.evidence($('physical-scope'), navigate, inspect);
  } else {
    physics.removeAttribute('aria-controls');
    physics.removeAttribute('aria-expanded');
    if (!lesson.layers.physics.inventory) lesson.evidence($('model-scope'), navigate, inspect);
  }
  setLayer(same && lesson.layers[mode] ? mode : lesson.start);
}
function inspect() {
  setLayer('native', true);
}
$('inspect-room').onclick = inspect;
$('close-gap').onclick = () => {
  physics.click();
  physics.focus();
};

// Surfaces expose the same mount/pause/dispose lifecycle. Changing a camera
// or inspecting missing hardware never re-admits the marble.
function setLayer(next, inspectWiring = false) {
  pause();
  const gap = $('physics-note');
  if (lesson.available.physics === 'open') {
    const show = next === 'physics' && gap.hidden;
    gap.hidden = !show;
    physics.setAttribute('aria-expanded', String(show));
    if (next === 'physics') return;
  }
  mode = next;
  const layer = lesson.layers[mode];
  active = inspectWiring && layer.inspect ? layer.inspect : layer;
  document.body.dataset.executionLayer = mode;
  for (const b of layers) b.setAttribute('aria-pressed', String(b.dataset.layer === mode));
  for (const host of document.querySelectorAll('[data-surface]')) host.hidden = host.id !== active.host;
  $('inspect-room').hidden = !active.inspect;
  text('mode-badge', active.badge);
  text('layer-note', active.note);
  if (active.host !== 'lower-window') clearStockView();
  if (active.mount) {
    const key = active.key ?? mode;
    if (!sessions.has(key)) {
      sessions.set(key, active.mount($(active.host)));
      if (active.inventory) {
        const details = document.createElement('details');
        details.className = 'installed';
        const label = document.createElement('summary');
        label.textContent = 'Installed parts';
        details.append(label);
        lesson.evidence(details, navigate, inspect);
        $('physical-scope').append(details);
      }
    }
    active.activate?.(sessions.get(key));
  } else if (active.host === 'upper-window') renderUpper();
  else showCircuit();
}
function showCircuit() {
  const inside = mode === 'native' && active.microscope;
  $('native-view').hidden = !inside;
  chooseLens(false);
  $('schedule').closest('label').hidden = !inside;
  $('source').closest('details').hidden = !traces.source;
  $('asm').closest('details').hidden = !traces.isa;
  controller.refresh(inside);
}
function chooseLens(inside) {
  $('room-section').hidden = !inside;
  $('graph-section').hidden = inside;
  $('detail').hidden = inside || !active.microscope;
  for (const id of ['contact', 'route', 'room-info']) $(id).hidden = !inside;
  $('view-room').setAttribute('aria-pressed', String(inside));
  $('view-circuit').setAttribute('aria-pressed', String(!inside));
}
for (const id of ['view-room', 'view-circuit'])
  $(id).onclick = () => {
    chooseLens(id === 'view-room');
    controller.refresh();
  };
function clearStockView() {
  stockView?.dispose();
  stockView = null;
  $('stock-view').hidden = true;
}
function syncDiagram() {
  if (!snapshot || active?.host !== 'lower-window') return;
  const {bits, cursor, cross} = snapshot;
  const stock = !!active.stock;
  if (stock) {
    $('stock-view').hidden = false;
    stockView ??= active.stock($('stock-view'));
    stockView.update(bits, cursor, cross);
  } else clearStockView();
  const diagram = mode === 'umc' && active.diagram && !show3d;
  $('direct-diagram').hidden = !diagram;
  $('show-schematic').hidden = mode !== 'umc' || !active.diagram || !active.microscope;
  $('graph-controls').hidden = diagram || stock;
  $('show-schematic').setAttribute('aria-pressed', String(show3d));
  text('show-schematic', show3d ? '2D wiring' : '3D wiring');
  if (diagram) active.diagram($('direct-diagram'), bits, cursor, cross);
}
$('direct-diagram').addEventListener('edit-diagram-input', (e) => {
  const {input, lesson: chapter} = lesson.run;
  chooseInput(editInput(chapter, input, 0, input[0] ^ (1 << e.detail)));
});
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
  const cursor = cursors[mode];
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
  const active = box.querySelector('.active-line');
  if (active) box.scrollTop = active.offsetTop - (box.clientHeight - active.clientHeight) / 2;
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
  const complete = cursor === rows.length - 1;
  if (complete) pauseTrace();
  timeline.update({
    phase: complete ? 'complete' : timer ? 'running' : cursor ? 'paused' : 'ready',
    canRun: !complete,
    canStep: !complete,
    extra: {finish: {disabled: complete}},
  });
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
  timeline.update({phase: 'running'});
  timer = setTimeout(
    () => {
      cursors[mode]++;
      renderUpper();
      if (timer) playTrace();
    },
    1000 / Number(timeline.speed),
  );
}
const timeline = playback($('upper-controls'), {
  ids: {
    run: 'upper-play',
    step: 'upper-step',
    reset: 'upper-reset',
    finish: 'upper-run',
    speed: 'upper-speed',
  },
  run: playTrace,
  resume: playTrace,
  pause() {
    pauseTrace();
    renderUpper();
  },
  step() {
    pauseTrace();
    cursors[mode]++;
    renderUpper();
  },
  reset() {
    pauseTrace();
    cursors[mode] = 0;
    renderUpper();
  },
  speed: {values: [1, 2, 5], value: 1},
  extra: [
    {
      id: 'finish',
      label: 'Finish',
      invoke() {
        cursors[mode] = traces[mode].length - 1;
        renderUpper();
      },
    },
  ],
});
$('prev-lesson').onclick = () => navigate(sequence[sequence.indexOf(lesson.id) - 1]);
$('next-lesson').onclick = () => navigate(sequence[sequence.indexOf(lesson.id) + 1]);
const groups = new Map();
for (const entry of catalog.values()) {
  if (!groups.has(entry.group)) {
    const group = document.createElement('optgroup');
    group.label = entry.group;
    groups.set(entry.group, group);
  }
  groups.get(entry.group).append(new Option(entry.name, entry.id));
}
$('chapter-picker').replaceChildren(...groups.values());
$('chapter-picker').onchange = (e) => navigate(e.target.value);
window.addEventListener('booklet-reset', (e) => openPage(e.detail.chapter.id, e.detail.run));
window.addEventListener('booklet-admitted', () => {
  traces = upperTraces(controller.run);
  cursors = {source: 0, isa: 0};
});
if (catalog.get(controller.initialMechanism)?.standalone) navigate(controller.initialMechanism);
else openPage(controller.chapter.id, controller.run);
