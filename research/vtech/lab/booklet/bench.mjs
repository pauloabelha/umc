import {observations} from './player.mjs';
import {makeCompact} from './compact/assembly.mjs';
import {createSimple} from './loop/simple.mjs';
import {partView} from './part-view.mjs';
import {passage} from './m08/board.mjs';
import {createLoop} from './loop/index.mjs';

function element(parent, tag, text, cls) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  e.textContent = text;
  parent.append(e);
  return e;
}
function wiring(host, exp) {
  host.querySelector('.wiring')?.remove();
  const details = element(host, 'details', '', 'bench-links wiring');
  element(details, 'summary', 'Parts and connections');
  if (exp.parts.some((p) => p.kind === 'M-08 Bit'))
    element(
      details,
      'p',
      'The exterior follows the kit guides and photos. Inside exposes the rocker. Colliders shows the surfaces used for contact. Dimensions are estimates.',
      'caption',
    );
  const from = (p) => p.component + '.' + p.port;
  element(
    details,
    'pre',
    exp.parts.map((p) => p.id + ' · ' + p.kind).join('\n') +
      '\n\n' +
      exp.connections.map((e) => from(e.from) + ' → ' + from(e.to)).join('\n'),
  );
}
export function ordinaryView(host, exp) {
  host.replaceChildren();
  const view = partView(host, exp);
  const state = element(host, 'output', '', 'm08-state');
  const evidence = document.getElementById('stock-evidence');
  wiring(evidence, exp);
  return {
    update(bits, cursor, cross) {
      view.update(exp.observation(bits, cross));
      host.dataset.pose = 1 - bits[0];
      host.dataset.out = cross?.out ?? '';
      const poses = Array.from(bits, (b) => 1 - b)
        .reverse()
        .join('');
      state.textContent =
        poses +
        (cross
          ? ' · ' +
            (cross.site ? 'B' : 'A') +
            '.' +
            (cross.out ? 'right' : 'left') +
            ' → ' +
            (cursor < 0 ? 'exit ' + cursor : cursor ? 'B' : 'A')
          : '');
    },
    dispose() {
      view.dispose();
      evidence.replaceChildren();
      host.replaceChildren();
    },
  };
}

// Pausing and changing perspective preserve the same world, including
// motor phase. Only the explicit reset, input edits and rewiring start over.
export function bench(host, kind, bit, mode, {builder, assembly}) {
  const simple = kind === 'simple-loop',
    counter = kind === 'counter',
    loop = simple || kind === 'loop' || counter,
    physical = mode === 'physics';
  host.replaceChildren();
  const controls = element(host, 'div', '', 'bit-controls');
  const button = (s, fn) => {
    const b = element(controls, 'button', s);
    b.onclick = fn;
    return b;
  };
  const play = button('Drop marble', () => {
    if (playing) pause();
    else {
      start();
      playing = true;
      // The first frame timestamp can predate the click. Use one clock.
      last = null;
      draw();
      frame = requestAnimationFrame(tick);
    }
  });
  play.className = 'primary';
  const single = button('Step', () => {
    pause();
    start();
    advance(physical ? 16 : 1);
  });
  button('Reset', () => load());
  const speed = element(controls, 'select', '');
  speed.setAttribute('aria-label', 'Simulation speed');
  for (const rate of [0.25, 1, 2, 4, 8, 16, 32]) {
    const opt = element(speed, 'option', rate + '×');
    opt.value = rate;
    opt.selected = rate === (loop && physical ? 8 : 1);
  }
  const toggle = loop
    ? button('Cut return', () => {
        cut = !cut;
        load();
      })
    : null;
  let material = 'B';
  const change =
    kind === 'loop'
      ? button('B · normal', () => {
          material = material === 'B' ? 'C' : 'B';
          load();
        })
      : null;
  const mount = element(host, 'div', '');
  mount.after(controls);
  const state = element(host, 'output', '', 'm08-state');
  const line = element(host, 'p', '', 'caption bench-caption');
  const laps = element(host, 'div', '', 'lap-strip');
  const history = element(host, 'details', '', 'bench-links');
  element(history, 'summary', 'Observed crossings');
  const trace = element(history, 'pre', '');
  const details = observations(line, history);
  host.append(details);
  let run,
    view,
    cut = false,
    frame,
    playing = false,
    last = 0,
    version = 0,
    started = false,
    credit = 0,
    seen = 0;
  function start() {
    if (!loop && run.snapshot().status === 'ready') run.drop();
    started = true;
    if (change) change.disabled = true;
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
  function draw() {
    const s = run.snapshot(),
      failed = s.status === 'failed';
    view.update(s.current);
    const result = failed
      ? 'fail'
      : s.status === 'ready' && s.laps
        ? 'pass'
        : !started
          ? 'ready'
          : playing
            ? 'running'
            : 'paused';
    Object.assign(host.dataset, {
      result,
      drops: s.laps,
      laps: s.laps,
      pose: s.bit ?? '',
      word: s.bit ?? '',
      out: s.out ?? '',
      time: s.current.time,
      cut,
    });
    play.textContent = playing ? 'Pause' : started && s.status === 'running' ? 'Play' : 'Drop marble';
    play.disabled = single.disabled = failed;
    const format = (n) => n.toString(2).padStart(['inc', 'dec', 'counter'].includes(kind) ? 2 : 1, '0');
    const clock = physical ? s.current.time.toFixed(2) + ' s' : s.current.time + ' steps';
    const label = loop
      ? 'Lap ' + s.laps + ' · ' + (s.current.component ?? 'off track')
      : 'Drop ' +
        s.laps +
        (s.status === 'ready' && s.exit != null
          ? ' · ' + (s.exit === -3 ? (kind === 'dec' ? 'underflow' : 'overflow') : 'exit ' + s.out)
          : '');
    state.textContent =
      (simple ? bit : format(s.bit)) + ' · ' + label + ' · ' + clock + (failed ? ' · ' + s.reason : '');
    const events = run.events;
    if (events.length !== seen) {
      if (loop) {
        const words = events.filter((e) => e.lap).map((e) => (simple ? String(e.laps) : format(e.bit)));
        laps.textContent = words.length ? 'Completed · ' + words.slice(-8).join('  →  ') : '';
        host.dataset.completed = words.slice(-16).join(',');
      }
      trace.textContent = events
        .slice(-60)
        .map((e) =>
          loop
            ? e.tick +
              '  ' +
              e.component +
              '.' +
              e.output +
              '  ' +
              (simple ? e.material : e.bit) +
              (e.lap ? '  ↺' : '')
            : e.marble +
              '  ' +
              (e.crossings ?? [e])
                .map((x) => (x.site ? 'B' : 'A') + '.' + (x.out ? 'right' : 'left') + ' @ ' + x.tick)
                .join(' → ') +
              '  → ' +
              format(e.word ?? e.pose),
        )
        .join('\n');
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
    credit += (Math.min(100, now - (last ?? now)) / 1000) * Number(speed.value) * (physical ? 960 : 4);
    last = now;
    const steps = Math.min(physical ? 768 : 4, Math.floor(credit));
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
    laps.textContent = '';
    host.dataset.completed = '';
    play.disabled = single.disabled = true;
    host.dataset.result = 'loading';
    state.textContent = 'Preparing parts…';
    if (change) {
      change.textContent = material === 'B' ? 'B · normal' : 'C · control';
      change.title = 'Change the marble and reset this run';
      change.disabled = started;
      host.dataset.material = material;
    }
    if (toggle) toggle.textContent = cut ? 'Restore return' : 'Cut return';
    try {
      const next = simple
        ? await createSimple({mode, cut, material: bit, base: assembly, builder})
        : loop
          ? await createLoop({
              bit,
              mode,
              cut,
              counter,
              make: cut ? (counter ? undefined : makeCompact) : () => assembly,
              ...(!counter && {material, mass: material === 'B' ? 0.002 : 0.004}),
            })
          : await passage(kind, bit, assembly);
      if (version !== epoch) {
        next.dispose();
        return;
      }
      if (!cut) {
        try {
          builder.check(next.exp);
        } catch (error) {
          next.dispose();
          throw error;
        }
      }
      run = next;
      view = partView(mount, change ? {...run.exp, material} : run.exp, {loop});
      wiring(details, run.exp);
      line.textContent = simple
        ? 'Closed circuit · the same marble crosses the lift inlet on each lap.'
        : loop
          ? physical
            ? counter
              ? 'Candidate · thirteen powered lifts. Stock fit open. Some mating surfaces overlap.'
              : 'One shared wheel · ' +
                (material === 'B' ? '2' : '4') +
                ' g marble. The Y guide, rim, mounts and wheel are experimental.'
            : 'One ' +
              material +
              ' marble. Step through each named outlet. A lap ends at the funnel neck.'
          : 'B · normal marble. Gravity and contact determine the exit. Hinge and receiver dimensions are estimates.';
      draw();
    } catch (e) {
      if (version === epoch) {
        host.dataset.result = 'fail';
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
