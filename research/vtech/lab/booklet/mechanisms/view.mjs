import {stageWithTools, observations} from '../player.mjs';
import {playback, portFields} from '../controls.mjs';
import {admittedTypes, assemblies, createSemantics} from './assembly.mjs';
import {notes, reading} from './observations.mjs';
import {createPhysical} from './physical.mjs';
import {createScene} from './scene.mjs';
import './style.css';

const el = (tag, text = '', cls = '') =>
  Object.assign(document.createElement(tag), {textContent: text, className: cls});
const button = (name, onclick) => Object.assign(el('button', name), {onclick});
const press = (b, value) => b.setAttribute('aria-pressed', String(value));
function references(board, info) {
  const box = el('details', '', 'evidence');
  box.append(el('summary', 'Wiring and evidence'), el('p', info.scope), el('p', info.proof));
  const wires = [
    ...Object.entries(board.entries).map(([p, to]) => [board.id + '.' + p, to]),
    ...board.edges.map((e) => [e.from, e.to]),
    ...Object.entries(board.exits).map(([from, p]) => [from, board.id + '.' + p]),
  ];
  box.append(el('pre', wires.map((pair) => pair.join(' → ')).join('\n')));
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
          'https://github.com/pauloabelha/umc/blob/feature/recursive-component-algebra/research/' + path,
      }),
    );
  }
  box.append(links);
  return box;
}

export function createMechanismView(name, host, component) {
  const info = notes(name),
    board = assemblies[name];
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
    modes = el('div', '', 'bar');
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
  function toggle(label, handler) {
    const b = button(label, () => {
      const on = b.getAttribute('aria-pressed') !== 'true';
      press(b, on);
      handler(on);
    });
    press(b, false);
    return b;
  }
  const follow = toggle('Follow', (on) => scene.follow(on));
  const trails = toggle('Paths', () => update());
  press(trails, true);
  const blocks = toggle('Cubes', (on) => appearance(on ? 'cubes' : 'parts'));
  const colliders = toggle('Colliders', (on) => appearance(on ? 'colliders' : 'parts'));
  function appearance(mode) {
    press(blocks, mode === 'cubes');
    press(colliders, mode === 'colliders');
    scene.appearance(mode);
  }
  const flat = button('2D', () => project(true)),
    orbit = button('3D', () => project(false));
  function project(isFlat) {
    press(flat, isFlat);
    press(orbit, !isFlat);
    scene.flat(isFlat);
  }
  modes.append(
    orbit,
    flat,
    colliders,
    blocks,
    follow,
    button('Fit', () => scene.fit()),
    trails,
  );
  function focus(leaf) {
    press(follow, false);
    scene.follow(false);
    for (const b of legend.children) press(b, b.dataset.part === leaf?.id);
  }
  for (const leaf of board.children) {
    const b = button(leaf.kind + ' · ' + leaf.id.split('/')[1], () => scene.focus(leaf.id));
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
      current().drop(material, inlet);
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
      fields: {material: {allowed: admittedTypes(state.waiting)}},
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
    for (const b of [...modes.children, ...legend.children]) b.disabled = true;
    status.textContent = 'Loading components…';
    try {
      const candidate = await createPhysical(name);
      if (disposed || version !== epoch) {
        candidate.dispose();
        return;
      }
      rig = candidate;
      net = createSemantics(name);
      scene = createScene(stage, board, rig, focus);
      for (const b of [...modes.children, ...legend.children]) b.disabled = false;
      appearance('parts');
      project(false);
      update();
    } catch (err) {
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
