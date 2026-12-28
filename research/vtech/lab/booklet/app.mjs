import {cameraBar} from './camera-tools.mjs';
import {playback, portFields} from './controls.mjs';
import {newRun} from './model.mjs';
import {initialChapter, chapterFor, inputChoices, presentRun} from './run-presentation.mjs';
import {CircuitView} from './circuit-view.mjs';
import {BookletRoom} from './appearance/room.mjs';
const $ = (id) => document.getElementById(id);
const query = new URLSearchParams(location.search),
  requested = query.get('lesson'),
  initialMechanism = query.get('mechanism') ?? requested;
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
let controls,
  inside = false,
  fast = false,
  generation = 0;
let selected = initialChapter(requested),
  run,
  presentation,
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
  history.replaceState(null, '', '?lesson=' + encodeURIComponent(l.id));
  $('input').replaceChildren(
    ...inputChoices(l).map(({index, label, selected}) => {
      const o = document.createElement('option');
      o.value = index;
      o.textContent = label;
      o.selected = selected;
      return o;
    }),
  );
  reset();
}
function boundary(b) {
  const {value, variables} = presentation.boundary(b);
  $('value').textContent = value;
  $('variables').textContent = variables;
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
  presentation = presentRun(run);
  controls = circuitControls(controls?.speed);

  $('visuals').dataset.direct = String(presentation.direct);
  displayBits = run.n.initial.slice();
  displayStages = new Uint8Array(displayBits.length);
  liveRooms.clear();
  lastCross = null;
  displayCursor = run.n.entry;
  controlSite = active = run.n.entry >> 1;
  circuitView.data = null;
  setProjection(false);
  selectRoomMode('parts');
  resetRoomCamera();
  circuitView.setNetwork(run.n, presentation.component);
  $('native-lattice').disabled = !presentation.expandable;
  circuitView.setNative(presentation.expanded);
  $('native-lattice').setAttribute('aria-pressed', String(circuitView.expanded));
  $('title').textContent = presentation.title;
  $('source').textContent = presentation.source;
  $('asm').textContent = presentation.assembly;
  $('log').replaceChildren();
  $('status').textContent = 'Ready';
  boundary(run.observed);
  $('explanation').textContent = presentation.explanation;
  $('checkpoint').textContent = 'Initial state';
  window.dispatchEvent(
    new CustomEvent('booklet-reset', {
      detail: {run, chapter: selected, construction: presentation.construction},
    }),
  );
  render();
}
function detail() {
  const i = focus ?? active;
  if (i == null) return;
  $('detail').textContent = presentation.detail(i, displayBits);
}
function render() {
  const complete = run.done && !queue.length;
  const phase = playing || fast ? 'running' : complete ? 'complete' : run.net.calls ? 'paused' : 'ready';
  controls.update({
    phase,
    canRun: !fast,
    canStep: !fast,
    extra: {
      contact: {hidden: !inside, disabled: fast},
      finish: {hidden: complete, disabled: fast},
    },
  });
  $('route-key').textContent = presentation.routeKey;

  window.dispatchEvent(
    new CustomEvent('booklet-render', {
      detail: {run, bits: displayBits, cursor: displayCursor, cross: lastCross},
    }),
  );
  if (!$('lower-window').hidden && !$('graph-section').hidden && !$('graph-controls').hidden)
    circuitView.update(displayBits, controlSite, lastEvent, lastCross, displayCursor, queue.length > 0);
  $('follow').setAttribute('aria-pressed', String(circuitView.follow));
  if (!$('lower-window').hidden && !$('graph-section').hidden && !$('graph-controls').hidden) detail();
  if (presentation.hasRooms && !$('lower-window').hidden && !$('room-section').hidden) drawMicroscope();
  $('calls').textContent = calls;
  $('contacts').textContent = shown;
  $('status').hidden = !complete && !$('status').textContent.startsWith('FAIL');
}
function drawMicroscope() {
  if (!presentation.hasRooms) return;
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
  const state = presentation.roomState(
    event,
    site === controlSite && controlSite !== null,
    displayBits[site],
    displayStages[site],
  );
  room3d.raw = roomMode === 'geometry';
  room3d.update(site, state, event ?? null, roomMode !== 'voxels', roomMode === 'top');
}
function resetRoomCamera() {
  room3d?.reset();
  $('room-follow').setAttribute('aria-pressed', 'false');
}
function selectRoomMode(mode) {
  roomMode = mode;
  for (const [id, m] of [
    ['room-orbit', 'parts'],
    ['room-geometry', 'geometry'],
    ['room-blocks', 'voxels'],
    ['room-top', 'top'],
  ])
    $(id).setAttribute('aria-pressed', String(m === mode));
}
function setRoomMode(mode) {
  selectRoomMode(mode);
  $('room3d').hidden = false;
  $('room-info').hidden = false;
  if (room3d) room3d.enabled = true;
  drawMicroscope();
}
// All ways of advancing use the same admission path. A partially
// displayed crossing belongs to the current request, even at a terminal.
function begin({inlet}) {
  if (queue.length || (!run.done && run.net.calls)) return;
  const repeat = run.done;
  run.begin(presentation.request(inlet));
  displayCursor = run.net.cursor;
  controlSite = active = displayCursor >> 1;
  if (repeat) {
    $('status').textContent = presentation.admitted;
    window.dispatchEvent(new CustomEvent('booklet-admitted'));
  }
}

function circuitControls(rate) {
  const fields = portFields(presentation.component).filter((field) => field.id === 'inlet');
  for (const field of fields) field.value = presentation.inlet;
  const play = (values) =>
    safe(() => {
      begin(values);
      playing = true;
      last = performance.now();
    });
  const advance = (values, whole) =>
    safe(() => {
      playing = false;
      begin(values);
      next();
      if (whole) while (queue.length) next();
    });
  return playback($('lower-controls'), {
    ids: {run: 'run', step: 'cross', reset: 'reset', contact: 'step', finish: 'finish', speed: 'speed'},
    fields,
    run: play,
    resume: play,
    pause: () =>
      safe(() => {
        playing = false;
      }),
    step: (values) => advance(values, true),
    reset: () => safe(reset),
    speed: {values: [1, 5, 20, 60, 240], value: Number(rate ?? 20), format: (n) => n + '/s'},
    extra: [
      {id: 'contact', label: 'One contact', invoke: (values) => advance(values, false)},
      {
        id: 'finish',
        label: 'Finish',
        invoke: (values) =>
          safe(() => {
            begin(values);
            finish();
          }),
      },
    ],
  });
}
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
  const event = presentation.contact(e, shown);
  displayBits[e.site] = event.bit;
  if (event.contact) {
    $('contact').textContent = event.contact;
    $('route').textContent = event.route;
  }
  log(event.log);
  if (!queue.length) {
    calls++;
    const a = batch.crossing;
    log(presentation.crossing(a, calls));
    displayBits = run.net.bits.slice();
    displayStages = run.net.stages.slice();
    liveRooms.clear();
    lastCross = a;
    displayCursor = a.next;
    controlSite = a.next >= 0 ? a.next >> 1 : null;
    boundary(batch.observed);
    $('checkpoint').textContent = presentation.checkpoint(batch.observed);
    if (batch.done) {
      playing = false;
      $('status').textContent = presentation.result;
    }
  } else $('status').textContent = 'Following native contacts';
}
function safe(fn) {
  try {
    fn();
    render();
  } catch (e) {
    playing = false;
    fast = false;
    $('status').textContent = 'FAIL: ' + e.message;
    render();
  }
}
function finish() {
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
}
$('input').onchange = $('schedule').onchange = () => safe(reset);
function frame(t) {
  requestAnimationFrame(frame);
  if (playing && t - last >= 1000 / +controls.speed) {
    const count = Math.min(20, Math.max(1, Math.floor(((t - last) * +controls.speed) / 1000)));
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
function setProjection(top) {
  circuitView.setTop(top);
  $('orbit').setAttribute('aria-pressed', String(!top));
  $('top').setAttribute('aria-pressed', String(top));
}
$('orbit').onclick = () => setProjection(false);
$('top').onclick = () => setProjection(true);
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
$('net').before(
  cameraBar({
    ids: {in: 'zoom-in', out: 'zoom-out', fit: 'overview'},
    zoom: (factor) => circuitView.changeZoom(factor),
    fit() {
      focus = null;
      circuitView.reset();
      resetRoomCamera();
      render();
    },
  }),
);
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
$('room3d').before(
  cameraBar({
    ids: {in: 'room-in', out: 'room-out', fit: 'room-reset'},
    zoom: (factor) => room3d?.changeZoom(factor),
    fit: resetRoomCamera,
  }),
);
select(selected);
window.__booklet = {
  initialMechanism,
  initialParameters: query,
  selectChapter(id) {
    select(chapterFor(id));
  },
  pause() {
    const active = playing || fast;
    playing = false;
    fast = false;
    generation++;
    if (active) render();
  },
  get chapter() {
    return selected;
  },
  get construction() {
    return presentation.construction;
  },
  get component() {
    return presentation.component;
  },
  refresh(contactMode = inside) {
    inside = contactMode;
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
