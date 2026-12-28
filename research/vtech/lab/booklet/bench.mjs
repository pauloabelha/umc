import {observations} from './player.mjs';
import {playback} from './controls.mjs';
import {partView} from './part-view.mjs';

function element(parent, tag, text, cls) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  e.textContent = text;
  parent.append(e);
  return e;
}
function wiring(host, {exp, skinNote}) {
  host.querySelector('.wiring')?.remove();
  const details = element(host, 'details', '', 'bench-links wiring');
  element(details, 'summary', 'Parts and connections');
  if (skinNote) element(details, 'p', skinNote, 'caption');
  const from = (p) => p.component + '.' + p.port;
  element(
    details,
    'pre',
    exp.parts.map((p) => p.id + ' · ' + p.kind).join('\n') +
      '\n\n' +
      exp.connections.map((e) => from(e.from) + ' → ' + from(e.to)).join('\n'),
  );
}
function display(host, state, view, {current, data, text}) {
  view.update(current);
  Object.assign(host.dataset, data);
  state.textContent = text;
}

export function ordinaryView(host, model) {
  host.replaceChildren();
  const view = partView(host, model.exp, model.scene);
  const evidence = document.getElementById('stock-evidence');
  const state = element(evidence, 'output', '', 'simulation-status');
  wiring(evidence, model);
  return {
    update(...args) {
      display(host, state, view, model.read(...args));
    },
    dispose() {
      view.dispose();
      evidence.replaceChildren();
      host.replaceChildren();
    },
  };
}

// Pausing and changing perspective preserve the same world, including
// motor phase. Only explicit reset, input edits and rewiring start over.
export function bench(host, model) {
  host.replaceChildren();
  const mount = element(host, 'div', '');
  const bar = playback(element(host, 'div', ''), {
    ...model.controls(load),
    run: play,
    resume: play,
    pause,
    step() {
      pause();
      start();
      advance(model.clock.step);
    },
    reset: load,
  });
  const state = element(host, 'output', '', 'simulation-status');
  const line = element(host, 'p', '', 'caption bench-caption');
  const completed = element(host, 'div', '', 'lap-strip');
  const history = element(host, 'details', '', 'bench-links');
  element(history, 'summary', 'Observed crossings');
  const trace = element(history, 'pre', '');
  const details = observations(line, history);
  host.append(details);
  let run,
    view,
    frame,
    playing = false,
    last,
    phase,
    version = 0,
    started = false,
    credit = 0,
    seen = 0;
  function start() {
    if (run.snapshot().status === 'ready') run.start?.();
    started = true;
  }
  function play() {
    start();
    playing = true;
    // The first frame timestamp can predate the click. Use one clock.
    last = null;
    draw();
    frame = requestAnimationFrame(tick);
  }
  function pause() {
    playing = false;
    cancelAnimationFrame(frame);
    if (run) draw();
  }
  function clear() {
    playing = false;
    cancelAnimationFrame(frame);
    run?.dispose();
    run = null;
    view?.dispose();
    view = null;
    mount.replaceChildren();
  }
  function update(next) {
    if (phase === next) return;
    phase = next;
    bar.update({phase, extra: model.actions()});
    host.dataset.result = phase === 'failed' ? 'fail' : phase === 'complete' ? 'pass' : phase;
  }
  function draw() {
    const s = run.snapshot();
    display(host, state, view, run.read(s));
    update(
      s.status === 'failed'
        ? 'failed'
        : !started
          ? 'ready'
          : s.status === 'ready'
            ? 'complete'
            : playing
              ? 'running'
              : 'paused',
    );
    const events = run.events;
    if (events.length !== seen) {
      const {words, lines} = run.history(events);
      completed.textContent = words.length ? 'Completed · ' + words.slice(-8).join('  →  ') : '';
      host.dataset.completed = words.slice(-16).join(',');
      trace.textContent = lines.join('\n');
      seen = events.length;
    }
  }
  function advance(n) {
    const s = run.step(n);
    if (s.status !== 'running') playing = false;
    draw();
  }
  function tick(now) {
    if (!playing) return;
    credit += (Math.min(100, now - (last ?? now)) / 1000) * Number(bar.speed) * model.clock.frequency;
    last = now;
    const steps = Math.min(model.clock.limit, Math.floor(credit));
    if (steps) {
      credit -= steps;
      advance(steps);
    }
    if (playing) frame = requestAnimationFrame(tick);
  }
  async function load() {
    const epoch = ++version;
    clear();
    started = false;
    credit = 0;
    seen = 0;
    trace.textContent = '';
    completed.textContent = '';
    host.dataset.completed = '';
    update('loading');
    state.textContent = 'Preparing parts…';
    try {
      const next = await model.open(bar.values);
      if (version !== epoch) {
        next.dispose();
        return;
      }
      run = next;
      view = partView(mount, run.exp, run.scene);
      wiring(details, run);
      Object.assign(host.dataset, run.data);
      line.textContent = run.caption;
      draw();
    } catch (e) {
      if (version === epoch) {
        clear();
        update('failed');
        state.textContent = e.message;
      }
    }
  }
  load();
  return {
    pause,
    dispose() {
      version++;
      clear();
      host.replaceChildren();
    },
  };
}
