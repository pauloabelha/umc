import {stageWithTools, observations} from '../player.mjs';
import {assemblies, createSemantics} from './assembly.mjs';
import {createPhysical} from './physical.mjs';
import {createScene} from './scene.mjs';
import './style.css';

const el = (tag, text = '', cls = '') =>
  Object.assign(document.createElement(tag), {textContent: text, className: cls});
const button = (name, onclick) => Object.assign(el('button', name), {onclick});
const press = (b, value) => b.setAttribute('aria-pressed', String(value));
const details = {
  merge: {
    scope:
      'Two proposed T-08 approaches feed the M-03 bowl. A downward crossing ends this test. The downstream T-10 spiral still jams in broader tests.',
    proof: 'The room model treats a merge as a wire joining a common destination.',
  },
  barrel: {
    scope:
      'A hinged M-18 tray releases the marbles onto a candidate T-08 receiver. First retention is checked at 1.5 s and rearm 3 s after the second drop. Wider tests found escapes and failed releases.',
    proof:
      'The room model releases two different marbles together. The tray may discharge them at different times.',
  },
  magnetic: {
    scope:
      'The amber rail follows the VTech illustrations. The T-17 bend and extended blue receiver are estimates. The isolated test starts the ball just beneath the rail. Shared bit tests the approach from the barrel.',
    proof: 'The room model assumes separation by material. It does not establish magnetic capture.',
  },
};

function references(board, info) {
  const box = el('details', '', 'evidence');
  box.append(el('summary', 'Wiring and evidence'), el('p', info.scope), el('p', info.proof));
  const wires = [
    ...Object.entries(board.entries).map(([p, to]) => [board.id + '.' + p, to]),
    ...board.edges.map((e) => [e.from, e.to]),
    ...Object.entries(board.exits).map(([from, p]) => [from, board.id + '.' + p]),
  ];
  box.append(el('pre', wires.map((pair) => pair.join(' → ')).join('\n')));
  box.append(
    el(
      'p',
      'The shells follow the inventory illustrations. Choose Colliders to see contact surfaces or Cubes to see their lattice cells. Tap the same button again to restore the shells.',
    ),
  );
  const links = el('div', '', 'bar');
  for (const [title, path] of [
    ['Trials', 'vtech/lab/booklet/mechanisms/receipt.jsonl'],
    [
      'Limits',
      'vtech/lab/booklet/' +
        (board.id === 'X' ? 'barrel-sorter-lateral-envelope.md' : 'receipts/README.md'),
    ],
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

export function createMechanismView(name, host) {
  const info = details[name],
    board = assemblies[name];
  const semantic = el('div'),
    panel = el('div'),
    physical = el('div');
  semantic.id = 'mechanism-diagram';
  panel.id = 'physical-window';
  physical.id = 'mechanism-physical-view';
  panel.append(physical);
  host.replaceChildren(semantic, panel);
  const stage = el('div', '', 'bit-stage mechanism-stage');
  const body = el('div', '', 'mechanism-session'),
    actions = el('div', '', 'bar playback'),
    modes = el('div', '', 'bar');
  const status = el('output'),
    caption = el('p', '', 'caption'),
    legend = el('div', '', 'bar');
  const pick = el('select');
  pick.setAttribute('aria-label', 'Marble');
  pick.append(new Option('B · normal', 'B'), new Option('C · control', 'C'));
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
  const follow = toggle('Follow marble', (on) => scene.follow(on));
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
  );
  if (name === 'magnetic') {
    modes.classList.add('sorter-tools');
    modes.append(trails);
  }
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
  const drops =
    name === 'merge'
      ? [
          button('Drop left', () => launch(pick.value, 'left')),
          button('Drop right', () => launch(pick.value, 'right')),
        ]
      : [button('Drop B', () => launch('B')), button('Drop C', () => launch('C'))];
  if (name === 'merge') actions.append(pick);
  const play = button('Play', () => {
    playing = !playing;
    last = 0;
    update();
  });
  const step = button('Step', () => {
    playing = false;
    advance();
    update();
  });
  const speed = el('select');
  speed.setAttribute('aria-label', 'Speed');
  for (const n of [0.25, 0.5, 1, 2, 4]) speed.append(new Option(n + '×', n, n === 1, n === 1));
  const reset = button('Reset', init);
  for (const button of drops) button.className = 'primary';
  actions.append(...drops, play, step, reset, speed);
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
    caption.textContent =
      name === 'magnetic'
        ? live
          ? 'Paths show the last measured flight of each marble. B is cyan, C is orange. Mounts are unmeasured.'
          : 'The M-56 is the magnetic rail. B drops into the T-17 bend. C reaches the blue receiver.'
        : 'B · normal, cyan. C · metal control, orange. ' +
          (live ? 'One step advances 1/960 s.' : 'One step marks one component.') +
          ' The gaps are free falls. Mounts and clearances are unmeasured.';
    update();
  }
  function launch(material, inlet) {
    current().drop(material, inlet);
    if (live && scene.paths) scene.paths.sample(rig.snapshot().balls[0], true);
    playing = true;
    credit = 0;
    last = 0;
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
    const {status: result, tick, history, waiting} = state;
    const row = history.at(-1),
      busy = result === 'running';
    if (!busy) playing = false;
    const count = history.reduce((n, r) => n + Number(r.status === 'pass'), 0);
    Object.assign(host.dataset, {result, tick, drops: count, pairs: name === 'barrel' ? count : 0});
    const action = playing ? 'Pause' : 'Play';
    if (play.textContent !== action) play.textContent = action;
    play.disabled = step.disabled = !busy;
    for (const [i, b] of drops.entries()) b.disabled = busy || result === 'fail' || waiting === 'BC'[i];
    pick.disabled = busy;
    const description = {
      ready: name === 'merge' ? 'Choose either inlet' : 'Ready for B or C',
      waiting: waiting + ' held · drop ' + (waiting === 'B' ? 'C' : 'B'),
      running: live ? 'In motion' : state.active,
      fail: 'Failed · ' + (row?.port ?? row?.cause ?? 'exit or readiness missing'),
      pass:
        (name === 'barrel' ? 'Both' : (row?.material ?? row?.balls?.join(''))) +
        ' → ' +
        (row?.port ?? row?.exit) +
        ' · ' +
        count +
        ' complete',
    }[result];
    status.textContent =
      description + '   ·   ' + (live ? (tick / 960).toFixed(3) + ' s' : tick + ' steps');
    trails.hidden = !live;
    scene.paths?.show(live && trails.getAttribute('aria-pressed') === 'true');
    scene.update(
      live ? rig.snapshot() : {active: net.active, balls: net.balls.map((material) => ({material}))},
    );
  }
  function loop(t) {
    if (disposed) return;
    if (playing) {
      const state = current();
      credit += ((last ? Math.min(t - last, 100) : 0) / 1000) * Number(speed.value) * (live ? 960 : 1.7);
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
    for (const b of body.querySelectorAll('button')) b.disabled = true;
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
      for (const b of body.querySelectorAll('button')) b.disabled = false;
      appearance('parts');
      project(false);
      update();
    } catch (err) {
      status.textContent = 'Unavailable · ' + err.message;
      reset.disabled = false;
    }
  }
  show(false);
  init();
  frame = requestAnimationFrame(loop);
  return {
    show,
    pause() {
      playing = false;
      update();
    },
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
