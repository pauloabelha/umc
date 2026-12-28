import {playback, portFields} from './controls.mjs';
import {installationNote, roomReading} from './room-observations.mjs';
import {stageWithTools, observations} from './player.mjs';
import {roomNavigation} from './room-navigation.mjs';
import {createScene} from './mechanisms/scene.mjs';

export function roomBench(host, input, semantic, layout, component) {
  function el(parent, tag, cls = '', text = '') {
    const node = Object.assign(document.createElement(tag), {className: cls, textContent: text});
    parent.append(node);
    return node;
  }
  let scene, worker, frame, playing, pending, state, last, credit, navigation;
  const body = el(host, 'section', 'simulation-session');
  const controls = el(body, 'div');
  function button(parent, label, onclick) {
    const b = el(parent, 'button', '', label);
    b.onclick = onclick;
    return b;
  }
  function resume() {
    playing = true;
    last = credit = 0;
    renderControls();
    schedule();
  }
  function start(message) {
    playing = true;
    last = credit = 0;
    send(message);
  }
  const bar = playback(controls, {
    fields: portFields(component).filter(({id}) => id === 'inlet'),
    prepare: () => start({prepare: true}),
    run: ({inlet}) => start({inlet}),
    pause,
    resume,
    step() {
      pause();
      send({count: 1});
    },
    reset: init,
    speed: {values: [0.25, 1, 4, 16, 64, ...(semantic ? [] : ['max'])], value: 4},
  });
  const stage = el(body, 'div', 'simulation-stage');
  const status = el(body, 'output', 'simulation-status');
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
  function updateView() {
    if (state && scene) navigation?.update(scene.update(state.view));
  }
  function watch(material, refresh = true) {
    press(follow, !!material);
    scene.watch(material);
    scene.follow(!!material);
    if (material && refresh) updateView();
  }
  const follow = toggle('Follow', (on) => {
    watch(on ? state.view.balls.at(-1)?.material : null);
    if (!on) scene.fit();
  });
  button(modes, 'Fit', () => scene.fit());
  const caption = el(body, 'p', 'caption');
  const trace = el(body, 'details', 'bench-links');
  el(trace, 'summary', '', 'Observed contacts');
  const log = el(trace, 'pre');
  const camera = stageWithTools(stage, modes);
  body.prepend(camera);
  body.append(observations(caption, trace));
  function pause() {
    playing = false;
    cancelAnimationFrame(frame);
    renderControls();
  }
  function clear() {
    pause();
    worker?.terminate();
    navigation?.dispose();
    navigation = null;
    scene?.dispose();
    stage.replaceChildren();
    scene = worker = state = null;
  }
  function send(msg) {
    pending = true;
    renderControls();
    worker.postMessage(msg);
  }
  function schedule() {
    cancelAnimationFrame(frame);
    if (!pending && playing)
      frame = requestAnimationFrame((t) => {
        if (!playing) return;
        if (bar.speed === 'max') {
          send({count: 8192});
          return;
        }
        credit += (last ? Math.min(100, t - last) : 16) * (semantic ? 0.004 : 0.96) * Number(bar.speed);
        last = t;
        const count = Math.min(512, Math.floor(credit));
        credit -= count;
        if (count) send({count});
        else schedule();
      });
  }
  function renderControls() {
    let phase = worker ? 'loading' : 'failed';
    if (state) {
      phase = state.phase;
      if (pending || phase === 'running') phase = playing ? 'running' : 'paused';
    }
    bar.update({
      phase,
      canStep: state?.phase === 'running' && !pending,
      fields: {inlet: {allowed: phase === 'ready' ? state.allowed : undefined}},
    });
    for (const b of modes.children) b.disabled = !scene;
    follow.disabled = !state?.view.balls.length;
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
    status.textContent = 'Preparing simulation…';
    Object.assign(host.dataset, {layout, result: 'loading', drops: 0});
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
      const {parts, view} = data;
      if (parts) {
        caption.textContent = installationNote(parts, semantic, layout);
        try {
          scene = createScene(stage, parts.board, parts, (leaf) => {
            navigation?.focus(leaf);
            press(follow, false);
            scene.follow(false);
          });
          navigation = roomNavigation(camera, scene, watch);
          for (const b of [follow, cubes, colliders]) press(b, false);
          project(false);
        } catch (err) {
          return fail(err.message);
        }
      }
      if (data.phase !== 'running') playing = false;
      if (data.admitted && navigation.selected !== 'all') watch(view.balls.at(-1)?.material, false);
      const reading = roomReading(data, semantic);
      Object.assign(host.dataset, reading.dataset);
      status.textContent = reading.text;
      log.textContent = reading.log;
      if (data.phase !== 'running' && follow.getAttribute('aria-pressed') === 'true') {
        watch(null);
        scene.fit();
      }
      updateView();
      renderControls();
      schedule();
    };
    send({input, semantic, layout, ports: component.inputs});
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
