import chapters from './chapters.json';

import {lessons, newRun, room} from './model.mjs';
import {CircuitView} from './circuit-view.mjs';
import {BookletRoom} from './appearance/room.mjs';
import {roomStart, parked} from '../../papers/umc-course/engine/one-barrel-net.mjs';
const $ = (id) => document.getElementById(id),
  names = {
    bit: 'Bit',
    loop: 'Loop',
    not: 'NOT',
    and: 'AND',
    or: 'OR',
    nand: 'NAND',
    if: 'IF',
    adder: '2-bit adder',
    jump: 'Jump',
    inc: 'INC · compiled',
    dec: 'DEC · compiled',
    decjz: 'DECJZ · compiled',
  };
const query = new URLSearchParams(location.search),
  requested = query.get('lesson'),
  initialMechanism = query.get('mechanism') ?? (requested === 'simple-loop' ? requested : null);
if (query.get('returns') === 'compact') $('room-layout').value = 'compact';
// A second experiment on the identical DEC board, with the underflow input.
const problem = {
  ...lessons.find((l) => l.id === 'direct-dec'),
  id: 'direct-problem',
  title: 'The DECJZ problem',
  example: [0],
};
const chaptersInBook = [...lessons, problem];
const circuitView = new CircuitView($('net'), (id) => {
  focus = id;
  circuitView.focus(id);
  detail();
  drawMicroscope();
});
let room3d = null,
  roomMode = 'parts',
  controlSite = null,
  displayCursor = null,
  lastCross = null,
  displayStages,
  liveRooms = new Map();
let construction = 'direct',
  fast = false,
  generation = 0;
let selected =
    chaptersInBook.find((x) => x.id === requested) ?? lessons.find((x) => x.id === 'direct-bit'),
  run,
  queue = [],
  batch,
  playing = false,
  displayBits,
  shown = 0,
  calls = 0,
  active = 0,
  focus = null,
  lastEvent = null,
  last = 0;
const log = (t) => {
  const li = document.createElement('li');
  li.textContent = t;
  $('log').prepend(li);
  while ($('log').children.length > 40) $('log').lastChild.remove();
};
function schedule() {
  const idle = $('schedule').value;
  return {seed: 7, priority: idle === 'hold' ? 'control' : idle === 'drain' ? 'helper' : 'random', idle};
}
function select(l) {
  selected = l;
  construction = l.direct ? 'direct' : 'compiled';
  $('visuals').dataset.direct = String(Boolean(l.direct));
  history.replaceState(null, '', '?lesson=' + encodeURIComponent(l.id));
  for (const b of document.querySelectorAll('#tabs button,#direct-tabs button'))
    b.setAttribute('aria-pressed', String(b.dataset.id === l.id));
  $('input').replaceChildren(
    ...l.inputs.map((a, i) => {
      const o = document.createElement('option');
      o.value = i;
      o.textContent = ['bidirectional', 'fixed-counter'].includes(l.direct)
        ? a[1].toUpperCase() + ' from ' + a[0].toString(2).padStart(2, '0')
        : a.join(', ');
      o.selected = JSON.stringify(a) === JSON.stringify(l.example);
      return o;
    }),
  );
  reset();
}
function boundary(b) {
  const variables = run.m?.variables ?? {};
  const decoded = Object.fromEntries(
    Object.entries(variables).map(([k, v]) => [k, Math.floor(b.data / 2 ** v.offset) % 2 ** v.width]),
  );
  $('value').textContent = decoded.y ?? (selected.id === 'adder' ? decoded.a : b.data);
  $('variables').textContent =
    Object.entries(decoded)
      .map(([k, v]) => k + ' = ' + v)
      .join(' · ') ||
    'Retained pose word: ' +
      b.data
        .toString(2)
        .padStart(
          ['counter', 'inc', 'dec', 'decjz', 'bidirectional', 'fixed-counter'].includes(selected.direct)
            ? 2
            : 1,
          '0',
        );
}
function reset() {
  generation++;
  fast = false;
  playing = false;
  queue = [];
  batch = null;
  lastEvent = null;
  focus = null;
  shown = 0;
  calls = 0;
  const input = selected.inputs[+$('input').value];
  run = newRun(selected, input, schedule());
  $('visuals').dataset.direct = String(Boolean(run.lesson.direct));
  displayBits = run.n.initial.slice();
  displayStages = new Uint8Array(displayBits.length);
  liveRooms.clear();
  lastCross = null;
  displayCursor = run.n.entry;
  controlSite = active = run.n.entry >> 1;
  circuitView.data = null;
  circuitView.setNetwork(run.n);
  $('native-lattice').disabled = run.n.initial.length > 2;
  circuitView.setNative(Boolean(run.lesson.direct) && run.net.kind !== 'ordinary-rockers');
  $('native-lattice').setAttribute('aria-pressed', String(circuitView.expanded));
  $('title').textContent = run.lesson.title ?? names[selected.id];
  const pages = chapters[selected.id] ?? [],
    previous = selected.direct === 'bidirectional';
  const book = previous
    ? '88c81a97f7b8c075efe974e75f62ae7df6c8f24c/research/vtech/papers/umc-course/Universal-Marble-Computer-Interactive.pdf'
    : 'main/research/vtech/papers/umc-course/Universal-Marble-Computer-Fixed-Wiring.pdf';
  $('chapter').hidden = !pages.length;
  $('chapter').href = 'https://github.com/pauloabelha/umc/blob/' + book + '#page=' + pages[0];
  $('chapter').textContent =
    (previous ? 'Previous booklet' : 'Fixed-Wiring booklet') +
    ' · ' +
    (pages.length === 1 ? 'p. ' + pages[0] : 'pp. ' + pages.join(', ')) +
    ' ↗';
  $('source-link').href =
    'https://github.com/pauloabelha/umc/blob/main/research/vtech/' +
    (selected.direct
      ? selected.direct === 'fixed-counter'
        ? 'papers/umc-course/primitives/fixed-wiring-six.mjs'
        : selected.direct === 'bidirectional'
          ? 'papers/umc-course/primitives/bidirectional-two-bit.mjs'
          : ['counter', 'inc', 'dec', 'decjz'].includes(selected.direct)
            ? 'papers/umc-course/primitives/two-bit.mjs'
            : 'lab/booklet/model.mjs'
      : 'papers/umc-course/lessons/' + (selected.id === 'jump' ? 'jump-source' : selected.id) + '.mjs');
  $('source-link').textContent = ['dec', 'jump'].includes(selected.id)
    ? 'Source listing ↓'
    : 'Circuit source ↗';
  if (['dec', 'jump'].includes(selected.id)) {
    $('source-link').href = '#source';
    $('source-link').target = '_self';
    $('source-link').onclick = () => {
      $('source').closest('details').open = true;
    };
  } else {
    $('source-link').target = '_blank';
    $('source-link').onclick = null;
  }
  $('source').textContent =
    run.m?.source ?? 'Direct component wiring; no MarbleC source for this construction.';
  $('asm').textContent = run.m?.assembly ?? 'Direct UMC component; no Marbly instruction asserted.';
  $('log').replaceChildren();
  $('status').textContent = 'Ready';
  boundary(run.observed);
  $('explanation').textContent =
    selected.id === 'not'
      ? 'A stays unchanged. The program tests A; only when A is zero does the marble execute the instruction that flips Y, initially zero. The Y value is decoded only at a completed instruction boundary.'
      : selected.direct === 'fixed-counter'
        ? 'PDF pages 47–49 and 57 · six switches, three paired bits. Both operations use exactly the printed fixed wiring. The third bit is cleared at every public exit. The selected exit is observed from the marble path.'
        : selected.direct === 'bidirectional'
          ? 'Two switches per bit, one fixed wire table. Select INC or DEC and an initial word. Each individual request executes the same four-switch component; the booklet’s chained replay preserves both bits and pending helpers.'
          : run.lesson.direct
            ? 'This direct UMC circuit has no compiler source. Every branch is a wire, and the observed bit belongs to a real model component.'
            : 'The source is compiled through the actual adjacent compilers; values are decoded only at completed instruction boundaries.';
  $('checkpoint').textContent = 'Initial state';
  window.dispatchEvent(
    new CustomEvent('booklet-reset', {detail: {run, chapter: selected, construction}}),
  );
  render();
}
for (const l of chaptersInBook) {
  const b = document.createElement('button');
  b.textContent = l.title ?? names[l.id];
  b.dataset.id = l.id;
  b.onclick = () => select(l);
  $(l.direct ? 'direct-tabs' : 'tabs').append(b);
}
function detail() {
  const i = focus ?? active;
  if (i == null) return;
  const out = Array.from(run.n.wire.slice(3 * i, 3 * i + 3)).map((x) =>
    x < 0 ? 'exit ' + x : 'room ' + (x >> 1) + ' ' + (x & 1 ? 'Blind' : 'Branch'),
  );
  $('detail').textContent =
    'Room ' +
    i +
    ' · ' +
    (run.u.hardware?.names?.[i] ?? run.u.names?.[i] ?? 'direct component') +
    ' · pose=' +
    (1 - displayBits[i]) +
    ' · outlets: ' +
    out.join(' | ');
}
function render() {
  const complete = run.done && !queue.length;
  $('again').hidden = !complete || ['fixed-counter', 'bidirectional', 'bit'].includes(run.lesson.direct);
  $('again').textContent = run.m
    ? 'Repeat with retained data'
    : ['loop', 'counter', 'shared'].includes(run.lesson.direct)
      ? 'Continue'
      : 'Drop marble';
  $('requests').replaceChildren();
  if (run.lesson.direct === 'shared' && !queue.length && !playing) {
    for (const [line, label] of ['Branch', 'Blind'].entries()) {
      const b = document.createElement('button');
      b.textContent = 'Drop · ' + label;
      b.onclick = () =>
        safe(() => {
          run.selectInlet(line);
          displayCursor = line;
          playing = true;
          last = performance.now();
        });
      $('requests').append(b);
    }
  }
  if (complete && ['bidirectional', 'fixed-counter'].includes(run.lesson.direct)) {
    for (const op of ['inc', run.lesson.direct === 'bidirectional' ? 'dec' : 'decjz']) {
      const b = document.createElement('button');
      b.textContent = 'Drop · ' + op.toUpperCase();
      b.onclick = () => launch(op);
      $('requests').append(b);
    }
  }
  $('route-key').textContent =
    selected.id === 'direct-problem'
      ? run.done && run.net.cursor === -3
        ? 'Underflow leaves 11. Drop again through the only inlet.'
        : run.laps > 1
          ? 'Read the actual exit. The ordinary inlet cannot distinguish a repair.'
          : 'Try 00, then send a second marble.'
      : run.lesson.direct === 'shared'
        ? 'Arrows show the next inlet on a continuous run. Choose either drop to make one request.'
        : run.m?.retained
          ? 'Retained image · declarations were loaded only once.'
          : '';

  window.dispatchEvent(
    new CustomEvent('booklet-render', {
      detail: {run, bits: displayBits, cursor: displayCursor, cross: lastCross},
    }),
  );
  if (!$('lower-window').hidden && !$('graph-controls').hidden)
    circuitView.update(displayBits, controlSite, lastEvent, lastCross, displayCursor, queue.length > 0);
  $('follow').setAttribute('aria-pressed', String(circuitView.follow));
  if (!$('lower-window').hidden && !$('graph-controls').hidden) detail();
  if (run.net.kind !== 'ordinary-rockers' && !$('lower-window').hidden && !$('room-section').hidden)
    drawMicroscope();
  $('calls').textContent = calls;
  $('contacts').textContent = shown;
  $('run').textContent = playing ? 'Pause' : 'Run';
  $('run').disabled = fast || (run.done && !queue.length);
  $('finish').disabled = fast || (run.done && !queue.length);
}
function drawMicroscope() {
  if (run.net.kind === 'ordinary-rockers') return;
  const site = focus ?? active;

  if (!room3d) {
    room3d = new BookletRoom($('room3d'), $('room-info'), {
      complementPose: true,
      compactSchematic: true,
    });
    room3d.enabled = true;
    room3d.setRoutingSketch(true);
    room3d.onManualFocus = () => {
      $('room-follow').setAttribute('aria-pressed', 'false');
      room3d.following = false;
    };
  }
  const event = lastEvent?.site === site ? lastEvent : liveRooms.get(site);
  let state = event
    ? {...event.room}
    : site === controlSite && controlSite !== null
      ? roomStart(run.net.cursor & 1, displayBits[site], displayStages[site])
      : {...parked(displayBits[site], displayStages[site]), control: null};
  if (event?.idle) state.control = null;
  room3d.raw = roomMode === 'geometry';
  room3d.update(site, state, event ?? null, roomMode !== 'voxels', roomMode === 'top');
}
function setRoomMode(mode) {
  roomMode = mode;
  $('room3d').hidden = false;
  $('room-info').hidden = false;
  for (const [id, m] of [
    ['room-orbit', 'parts'],
    ['room-geometry', 'geometry'],
    ['room-blocks', 'voxels'],
    ['room-top', 'top'],
  ])
    $(id).setAttribute('aria-pressed', String(m === mode));
  if (room3d) room3d.enabled = true;
  drawMicroscope();
}
function admit(request) {
  run.admit(request);
  displayCursor = run.net.cursor;
  controlSite = active = displayCursor >> 1;
  $('status').textContent = run.m
    ? 'Restarted at PC 0 with retained data.'
    : 'New marble · retained state';
  window.dispatchEvent(new CustomEvent('booklet-admitted'));
}
function launch(op) {
  safe(() => {
    if (run.done && !queue.length) admit(op);
    playing = true;
    last = performance.now();
  });
}
$('again').onclick = () => launch();
function next() {
  if (!queue.length) {
    if (run.done) {
      playing = false;
      return;
    }
    batch = run.step();
    queue = batch.events.slice();
  }
  const e = queue.shift();
  lastEvent = e;
  liveRooms.set(e.site, e);
  active = e.site;
  if (circuitView.follow) focus = null;
  if (!e.idle) controlSite = e.site;
  shown++;
  displayBits[e.site] = e.kind === 'rocker' ? e.bit : e.room.bit;
  if (e.kind === 'rocker') {
    log('B · ' + e.path.join(' → ') + ' · ' + e.oldPose + ' → ' + e.newPose);
  } else {
    $('contact').textContent =
      'Room ' +
      e.site +
      ' · ' +
      e.part +
      ' · ' +
      e.marble +
      ' · ' +
      e.who +
      (e.idle ? ' · pending helper return' : '');
    $('route').textContent =
      'Exact local routes: ' +
      [...e.ingressIds, ...e.routeIds]
        .map((i) => room.routes[i].from + ' → ' + room.routes[i].to)
        .join(' / ');
    log('Contact ' + shown + ' · ' + e.part + ' · room ' + e.site);
  }
  if (!queue.length) {
    calls++;
    const a = batch.crossing;
    log(
      'Crossing ' +
        calls +
        ' · ' +
        (run.net.kind === 'ordinary-rockers' ? 'seesaw ' : 'room ') +
        a.site +
        ' ' +
        a.entrance +
        ' pose:' +
        (1 - a.old) +
        '→' +
        (1 - a.bit) +
        ' · exit ' +
        a.out +
        ' → ' +
        a.next,
    );
    displayBits = run.net.bits.slice();
    displayStages = run.net.stages.slice();
    liveRooms.clear();
    lastCross = a;
    displayCursor = a.next;
    controlSite = a.next >= 0 ? a.next >> 1 : null;
    boundary(batch.observed);
    $('checkpoint').textContent =
      'Last completed instruction/loop boundary · ' +
      (batch.observed.pc == null ? '' : 'PC ' + batch.observed.pc + ' · ') +
      'contacts + debt = ' +
      run.net.contacts +
      ' + ' +
      run.net.debt +
      ' = ' +
      run.net.baseCost;
    if (batch.done) {
      playing = false;
      $('status').textContent = 'PASS · independent UMC and VTech-Net agree';
      if (run.lesson.direct === 'dec' && run.net.cursor === -3)
        $('status').textContent += ' · UNDERFLOW';
      if (run.lesson.direct === 'inc' && run.net.cursor === -3) $('status').textContent += ' · OVERFLOW';
      if (run.lesson.direct === 'decjz')
        $('status').textContent += ' · ' + (run.net.cursor === -3 ? 'ZERO' : 'DECREMENTED');
      if (run.lesson.direct === 'fixed-counter' || run.lesson.direct === 'bidirectional')
        $('status').textContent +=
          ' · ' +
          {
            '-2': 'INCREMENTED',
            '-3': 'OVERFLOW',
            '-4': run.lesson.direct === 'bidirectional' ? 'UNDERFLOW' : 'ZERO',
            '-5': 'DECREMENTED',
          }[run.net.cursor];
      if (['counter', 'loop', 'shared'].includes(run.lesson.direct))
        $('status').textContent += ' · ' + run.laps + ' boundaries observed';
    }
  } else $('status').textContent = 'Following native contacts';
}
function safe(fn) {
  try {
    fn();
    render();
  } catch (e) {
    playing = false;
    $('status').textContent = 'FAIL: ' + e.message;
    render();
  }
}
$('finish').onclick = () => {
  if (fast) return;
  playing = false;
  fast = true;
  const epoch = ++generation;
  const batch = () => {
    if (epoch !== generation) return;
    safe(() => {
      for (let i = 0; i < 64 && (!run.done || queue.length); i++) {
        next();
        while (queue.length) next();
      }
      if (run.done) {
        fast = false;
      } else requestAnimationFrame(batch);
    });
  };
  batch();
};
$('run').onclick = () =>
  safe(() => {
    playing = !playing;
  });
$('step').onclick = () =>
  safe(() => {
    playing = false;
    next();
  });
$('cross').onclick = () =>
  safe(() => {
    playing = false;
    if (run.done && !queue.length) admit();
    next();
    while (queue.length) next();
  });
$('reset').onclick = () => safe(reset);
$('input').onchange = $('schedule').onchange = () => safe(reset);
function frame(t) {
  requestAnimationFrame(frame);
  if (playing && t - last >= 1000 / +$('speed').value) {
    const count = Math.min(20, Math.max(1, Math.floor(((t - last) * +$('speed').value) / 1000)));
    last = t;
    safe(() => {
      for (let i = 0; i < count && playing; i++) {
        next();
        if (document.body.dataset.executionLayer === 'umc') while (queue.length) next();
      }
    });
  }
}
requestAnimationFrame(frame);
$('orbit').onclick = () => {
  circuitView.setTop(false);
  $('orbit').setAttribute('aria-pressed', 'true');
  $('top').setAttribute('aria-pressed', 'false');
};
$('top').onclick = () => {
  circuitView.setTop(true);
  $('top').setAttribute('aria-pressed', 'true');
  $('orbit').setAttribute('aria-pressed', 'false');
};
$('native-lattice').onclick = () => {
  circuitView.setNative(!circuitView.expanded);
  $('native-lattice').setAttribute('aria-pressed', String(circuitView.expanded));
  render();
};
$('follow').onclick = () => {
  circuitView.setFollow(!circuitView.follow);
  focus = null;
  render();
};
$('zoom-in').onclick = () => circuitView.changeZoom(1.4);
$('zoom-out').onclick = () => circuitView.changeZoom(1 / 1.4);
$('overview').onclick = () => {
  focus = null;
  circuitView.reset();
  if (room3d) room3d.reset();
  render();
};
$('room-orbit').onclick = () => setRoomMode('parts');
$('room-geometry').onclick = () => setRoomMode('geometry');
$('room-blocks').onclick = () => setRoomMode('voxels');
$('room-top').onclick = () => setRoomMode('top');
$('room-follow').onclick = () => {
  room3d.setFollow(!room3d.following);
  $('room-follow').setAttribute('aria-pressed', String(room3d.following));
};
$('room-focus').onclick = () => {
  room3d.focus();
};
$('room-reset').onclick = () => {
  if (room3d) room3d.reset();
};
$('room-in').onclick = () => {
  if (room3d) room3d.changeZoom(1.4);
};
$('room-out').onclick = () => {
  if (room3d) room3d.changeZoom(1 / 1.4);
};
select(selected);
window.__booklet = {
  initialMechanism,
  pause() {
    playing = false;
    fast = false;
    generation++;
    $('run').textContent = 'Run';
  },
  get chapter() {
    return selected;
  },
  get construction() {
    return construction;
  },
  refresh() {
    render();
  },
  get run() {
    return run;
  },
  get queued() {
    return queue.length;
  },
  get displayedContacts() {
    return shown;
  },
};
