import {viewToolbar} from '../view-toolbar.mjs';
import {stageWithTools, observations} from '../player.mjs';
import {playback, portFields} from '../controls.mjs';
import {preview} from './assembly.mjs';
import {reading} from './observations.mjs';
import {createScene} from './scene.mjs';

const el = (tag, text = '', cls = '') =>
  Object.assign(document.createElement(tag), {textContent: text, className: cls});
const button = (name, onclick) => Object.assign(el('button', name), {onclick});
const press = (b, value) => b.setAttribute('aria-pressed', String(value));
function references(board, info) {
  const box = el('details', '', 'evidence');
  box.append(el('summary', 'Wiring and evidence'), el('p', info.scope), el('p', info.proof));
  const edges = board.wires.map(({from, to}) => from + ' → ' + to);
  box.append(el('pre', edges.join('\n')));
  box.append(el('p', info.appearance));
  const links = el('div', '', 'bar');
  for (const [title, path] of [
    ['Trials', 'vtech/lab/booklet/mechanisms/receipt.jsonl'],
    ['Limits', 'vtech/lab/booklet/' + info.limits],
  ]) {
    links.append(
      Object.assign(el('a', title + ' ↗'), {
        target: '_blank',
        rel: 'noopener',
        href:
          'https://github.com/pauloabelha/umc/blob/main/research/' + path,
      }),
    );
  }
  box.append(links);
  return box;
}

export function createMechanismView(component, host) {
  const board = component.describe();
  const info = board.presentation.notes;
  const semantic = el('div'),
    panel = el('div'),
    physical = el('div');
  semantic.id = 'mechanism-diagram';
  panel.id = 'physical-window';
  physical.id = 'mechanism-physical-view';
  panel.append(physical);
  host.replaceChildren(semantic, panel);
  const stage = el('div', '', 'simulation-stage mechanism-stage');
  const body = el('div', '', 'simulation-session'),
    actions = el('div'),
    modes = el('div');
  const status = el('output', '', 'simulation-status'),
    caption = el('p', '', 'caption'),
    legend = el('div', '', 'bar');
  let disposed = false,
    epoch = 0,
    frame = 0,
    last = 0,
    credit = 0,
    live = false,
    playing = false;
  let rig, net, scene;
  const current = () => (live ? rig : net);
  const controls = new WeakMap();
  const types = [...new Set(Object.values(component.inputTypes).flat())];
  const view = viewToolbar(modes, {
    flat: (on) => scene.flat(on),
    appearance: (mode) => scene.appearance(mode),
    follow(on) {
      scene.follow(on);
      if (on) update();
    },
    fit: () => scene.fit(),
  });
  const trails = view.toggle('paths', 'Paths', true, update);
  trails.hidden = true;
  function focus(leaf) {
    view.follow(false);
    for (const b of legend.children) press(b, b.dataset.part === leaf?.id);
  }
  for (const leaf of board.children) {
    const b = button(leaf.kind + ' · ' + leaf.id.split('/').at(-1), () => scene.focus(leaf.id));
    b.dataset.part = leaf.id;
    legend.append(b);
  }
  function setPlaying(value) {
    playing = value;
    last = 0;
    update();
  }
  const bar = playback(actions, {
    fields: portFields(component),
    run: ({material, inlet}) => {
      controls.get(current()).send(inlet, material);
      if (live) scene.paths?.sample(rig.snapshot().balls[0], true);
      credit = 0;
      setPlaying(true);
    },
    pause: () => setPlaying(false),
    resume: () => setPlaying(true),
    step: () => {
      playing = false;
      advance();
      update();
    },
    reset: init,
    speed: {values: [0.25, 0.5, 1, 2, 4], value: 1},
  });
  body.append(
    stageWithTools(stage, modes, legend),
    actions,
    status,
    observations(caption, references(board, info)),
  );
  function show(value) {
    playing = false;
    live = value;
    semantic.hidden = live;
    panel.hidden = !live;
    (live ? physical : semantic).replaceChildren(body);
    caption.textContent = live ? info.physical : info.semantic;
    update();
  }
  // Sample every fourth 960 Hz step, even when a frame spans the
  // entire flight. At the outlet the solver has already removed the body.
  function advance() {
    const state = current();
    state.step();
    if (!live || !scene.paths) return;
    if (state.status !== 'running') scene.paths.sample(state.history.at(-1));
    else if (state.tick % 4 === 0) scene.paths.sample(state.snapshot().balls[0]);
  }
  function update() {
    const state = current(),
      host = live ? physical : semantic;
    if (!state || !scene) return;
    const busy = state.status === 'running';
    if (!busy) playing = false;
    const {dataset, text} = reading(state, live);
    Object.assign(host.dataset, dataset);
    status.textContent = text;
    bar.update({
      phase: busy ? (playing ? 'running' : 'paused') : state.status === 'fail' ? 'failed' : 'ready',
      canStep: busy,
      fields: {material: {allowed: busy ? types : types.filter(m => controls.get(state).allowed(m).length)}},

    });
    trails.hidden = !live || !scene.paths;
    scene.paths?.show(live && trails.getAttribute('aria-pressed') === 'true');
    scene.update(
      live ? rig.snapshot() : {active: net.active, balls: net.balls.map((material) => ({material}))},
    );
  }
  function loop(t) {
    if (disposed) return;
    if (playing) {
      const state = current();
      credit += ((last ? Math.min(t - last, 100) : 0) / 1000) * Number(bar.speed) * (live ? 960 : 1.7);
      last = t;
      while (credit >= 1 && state.status === 'running') {
        advance();
        credit--;
      }
      update();
    }
    frame = requestAnimationFrame(loop);
  }
  async function init() {
    const version = ++epoch;
    playing = false;
    scene?.dispose();
    scene = null;
    rig?.dispose();
    rig = null;
    for (const host of [semantic, physical]) host.dataset.result = 'loading';
    bar.update({phase: 'loading'});
    view.enable(false);
    for (const b of legend.children) b.disabled = true;
    status.textContent = 'Loading components…';
    try {
      const candidate = await component.physics();
      if (disposed || version !== epoch) {
        candidate.dispose();
        return;
      }
      rig = candidate;
      net = preview(component);
      controls.set(net, component.admissions(net));
      controls.set(rig, component.admissions(rig));
      scene = createScene(stage, board, rig, focus);
      view.enable(true);
      for (const b of legend.children) b.disabled = false;
      view.reset();
      update();
    } catch (err) {
      if (disposed || version !== epoch) return;
      rig?.dispose();
      rig = null;
      status.textContent = 'Unavailable · ' + err.message;
      for (const host of [semantic, physical]) host.dataset.result = 'fail';
      bar.update({phase: 'failed'});
    }
  }
  show(false);
  init();
  frame = requestAnimationFrame(loop);
  return {
    show,
    pause: () => setPlaying(false),
    dispose() {
      disposed = true;
      cancelAnimationFrame(frame);
      scene?.dispose();
      rig?.dispose();
      semantic.replaceChildren();
      physical.replaceChildren();
    },
  };
}
