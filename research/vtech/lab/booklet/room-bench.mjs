import {createScene} from './mechanisms/scene.mjs';

export function roomBench(host, bit, semantic = false) {
  function el(parent, tag, cls = '', text = '') {
    const node = Object.assign(document.createElement(tag), {className: cls, textContent: text});
    parent.append(node);
    return node;
  }
  let scene, worker, frame, playing, pending, state, last, credit;
  const body = el(host, 'section', 'powered-room');
  const controls = el(body, 'div', 'bit-controls');
  function button(parent, label, onclick) {
    const b = el(parent, 'button', '', label);
    b.onclick = onclick;
    return b;
  }
  const drops = ['Place B', 'Branch', 'Blind'].map((s, i) =>
    button(controls, s, () => {
      send({inlet: ['helper', 'S', 'L'][i]});
      drops.forEach((b) => (b.disabled = true));
      playing = true;
      last = credit = 0;
    }),
  );
  const play = button(controls, 'Play', () => {
    playing = !playing;
    last = credit = 0;
    renderControls();
    schedule();
  });
  const step = button(controls, 'Step', () => {
    playing = false;
    send({count: 1});
    renderControls();
  });
  const speed = el(controls, 'select');
  speed.setAttribute('aria-label', 'Simulation speed');
  for (const n of [0.25, 1, 4, 16, 64]) speed.append(new Option(n + '×', n, n === 4, n === 4));
  if (!semantic) speed.append(new Option('Max', 'max'));
  button(controls, 'Reset', init);
  const stage = el(body, 'div', 'bit-stage');
  const status = el(body, 'output', 'm08-state');
  const modes = el(body, 'div', 'part-bar');
  function toggle(label, fn) {
    const b = button(modes, label, () => {
      const enabled = b.getAttribute('aria-pressed') !== 'true';
      press(b, enabled);
      fn(enabled);
    });
    return b;
  }
  function press(b, on) {
    b.setAttribute('aria-pressed', String(on));
  }
  const fit = toggle('All tracks', (on) => scene.fitReturns(on));
  const orbit = button(modes, '3D', () => project(false)),
    flat = button(modes, '2D', () => project(true));
  function project(on) {
    press(flat, on);
    press(orbit, !on);
    scene.flat(on);
  }
  const cubes = toggle('Cubes', (on) => appearance(on ? 'cubes' : 'parts'));
  const colliders = toggle('Colliders', (on) => appearance(on ? 'colliders' : 'parts'));
  function appearance(mode) {
    press(cubes, mode === 'cubes');
    press(colliders, mode === 'colliders');
    scene.appearance(mode);
  }
  const follow = toggle('Follow marble', (on) => scene.follow(on));
  button(modes, 'Fit', () => scene.fit());
  const caption = el(body, 'p', 'caption');
  const trace = el(body, 'details', 'bench-links');
  el(trace, 'summary', '', 'Observed contacts');
  const log = el(trace, 'pre');
  function pause() {
    playing = false;
    cancelAnimationFrame(frame);
    renderControls();
  }
  function clear() {
    pause();
    worker?.terminate();
    scene?.dispose();
    stage.replaceChildren();
    scene = worker = state = null;
  }
  function send(msg) {
    pending = true;
    worker.postMessage(msg);
  }
  function schedule() {
    cancelAnimationFrame(frame);
    if (!pending && playing)
      frame = requestAnimationFrame((t) => {
        if (!playing) return;
        if (speed.value === 'max') {
          send({count: 8192});
          return;
        }
        credit +=
          (last ? Math.min(100, t - last) : 16) * (semantic ? 0.004 : 0.96) * Number(speed.value);
        last = t;
        const count = Math.min(512, Math.floor(credit));
        credit -= count;
        if (count) send({count});
        else schedule();
      });
  }
  function renderControls() {
    const live = state?.status === 'running';
    play.disabled = !live;
    step.disabled = !live || pending;
    play.textContent = playing ? 'Pause' : 'Play';
    for (const [i, b] of drops.entries()) {
      b.disabled =
        pending || !(i === 0 ? state?.status === 'ready' : ['waiting', 'pass'].includes(state?.status));
    }
    for (const b of modes.children) b.disabled = !scene;
  }
  function fail(error) {
    clear();
    renderControls();
    host.dataset.result = 'fail';
    status.textContent = 'Simulation unavailable · ' + error;
  }
  function init() {
    clear();
    log.textContent = '';
    status.textContent = 'Preparing powered returns…';
    Object.assign(host.dataset, {result: 'loading', drops: 0});
    const instance = (worker = new Worker(new URL('./room-worker.mjs', import.meta.url), {
      type: 'module',
    }));
    worker.onerror = (e) => {
      if (instance === worker) fail(e.message);
    };
    worker.onmessage = ({data}) => {
      if (worker !== instance) return;
      if (data.error) return fail(data.error);
      pending = false;
      state = data;
      const {parts, view, status: result, latest, tick, events, completed} = data;
      if (parts) {
        const lifts = parts.returnExp.parts.filter((p) => p.kind === 'FerryElevator').length;
        caption.textContent =
          lifts +
          ' powered wheels · ' +
          (semantic
            ? 'Each marker identifies the contacted part. B must return before the next request.'
            : 'Experimental 40 mm extension at merge3. Repeated Blind may miss the barrel. Wait for B and both phase levers to settle.');
        try {
          scene = createScene(stage, parts.board, parts, () => {
            press(follow, false);
            scene.follow(false);
          });
          for (const b of [fit, follow, cubes, colliders]) press(b, false);
          project(false);
        } catch (err) {
          return fail(err.message);
        }
      }
      if (result !== 'running') playing = false;
      Object.assign(host.dataset, {
        result,
        drops: completed,
        word: view.word,
        time: semantic ? tick : tick / 960,
        out: latest?.exit ?? '',
      });
      const label = {
        ready: 'Load one resident marble',
        waiting: 'B held',
        pass: 'Exit ' + latest?.exit,
        running: events.at(-1)?.port ?? 'In motion',
        fail: 'Failed · ' + latest?.cause + (events.length ? ' after ' + events.at(-1).port : ''),
      }[result];
      status.textContent =
        'D = ' +
        view.word +
        ' · ' +
        label +
        ' · ' +
        (semantic ? tick + ' rounds' : (tick / 960).toFixed(2) + ' s');
      log.textContent = events.map((e) => e.tick + '  ' + e.material + '  ' + e.port).join('\n');
      scene.update(view);
      renderControls();
      schedule();
    };
    send({bit, semantic});
    renderControls();
  }
  init();
  return {
    pause,
    dispose() {
      clear();
      body.remove();
    },
  };
}
