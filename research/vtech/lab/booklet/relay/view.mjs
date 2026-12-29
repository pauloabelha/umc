import {playback, portFields} from '../controls.mjs';
import {diagram} from './diagram.mjs';
import {roomSession, topology} from './semantic.mjs';
import {kitSession} from './native.mjs';

const title = {
  B: 'the barrel',
  C: 'phase rocker C',
  H: 'phase rocker H',
  B1: 'Barrel 1',
  B2: 'Barrel 2',
  Lexit: 'exit 2',
  0: 'exit 0',
  1: 'exit 1',
};
const name = (id) => title[id] ?? id;
function describe(frame, previous) {
  const {contact, bits, paths, events} = frame;
  if (events) {
    return events
      .map((e) => e.token.material + ' · ' + e.id + ' → ' + (e.output ?? 'held'))
      .join('  /  ');
  }
  const action = paths.at(-1);
  const who = action.token.material;
  if (contact in bits)
    return `${who} flips ${name(contact)} from ${previous.bits[contact]} to ${bits[contact]}.`;
  if (action.from === paths.at(-2)?.from) return 'B and C tip ' + name(contact) + ' together.';
  const dest = frame.marbles[who];
  if (frame.exit && who === 'C' && !frame.ready) return 'C exits at 2. B still has to return.';
  if (who === 'B' && frame.ready) return 'B is home. The next request can start.';
  const waiting = dest === 'B2' && frame.marbles.B !== frame.marbles.C;
  return `${contact} sends ${who} to ${name(dest)}${waiting ? ' to wait' : ''}.`;
}

export function mountRoom(host, component, mode, back) {
  const kit = mode === 'kit';
  const single = mode === 'single';
  const pose = component.initialState().children.D.value;
  const controls = document.createElement('div');
  const wrap = document.createElement('section');
  wrap.className = 'room-map';
  const line = document.createElement('output');
  line.setAttribute('aria-live', 'polite');
  const details = document.createElement('details');
  details.className = 'observations';
  const log = document.createElement('ol');
  details.append(document.createElement('summary'), log);
  details.firstChild.textContent = 'Run details';
  let session, frame, clock, timer;
  const fields = portFields(component).filter((f) => f.id === 'inlet');
  fields[0].value = 'L';
  if (!kit)
    fields.push({
      id: 'priority',
      label: 'Order',
      value: 'C',
      options: [
        {value: 'C', label: 'C first'},
        {value: 'B', label: 'B first'},
      ],
    });
  const bar = playback(controls, {
    fields,
    speed: {value: 1, values: [0.5, 1, 2, 5]},
    run: play,
    resume: play,
    pause,
    reset,
    step: () => {
      stop();
      advance();
    },
    extra: [{id: 'finish', label: 'Finish', invoke: finish}],
  });
  function begin() {
    session = kit ? kitSession(component) : roomSession(pose, {single});
    frame = session.snapshot();
    clock = 0;
    log.replaceChildren();
  }
  begin();
  const edges = kit
    ? session.edges
    : topology(single).edges.map(([from, to]) => ({
        from,
        to,
        source: from.split('.')[0],
        destination: to.split('.')[0],
      }));
  const map = diagram(mode, edges);
  const key = document.createElement('div');
  key.className = 'room-key';
  const tally = document.createElement('strong');
  for (const [who, role] of [
    ['B', 'Helper'],
    ['C', 'Control'],
  ]) {
    const label = document.createElement('span');
    const bead = document.createElement('b');
    bead.className = 'cf-marble';
    bead.dataset.material = bead.textContent = who;
    label.append(bead, ' ', role);
    key.append(label);
  }
  key.append(tally);
  const guide = document.createElement('p');
  guide.className = 'caption';
  guide.textContent = single
    ? 'X, S0 and S1 sort by type. The dark switches C and H track each marble’s visit. D stores the bit.'
    : 'X1, X2, S0 and S1 sort by type. D stores the bit.' + (kit ? ' Y marks a merge.' : '');
  wrap.append(controls, key, map.svg, line, guide, details);
  if (back) {
    const button = document.createElement('button');
    button.className = 'back-to-interface';
    button.textContent = 'Back to switch';
    button.onclick = back;
    wrap.append(button);
  }
  host.replaceChildren(wrap);

  function show() {
    map.show(frame, bar.values.inlet);
    const phase = timer ? 'running' : frame.ready ? 'ready' : 'paused';
    bar.update({phase});
    const exit = frame.exit === 'Lexit' ? '2' : frame.exit;
    tally.textContent =
      'D = ' +
      frame.pose +
      (exit ? '  ·  Exit ' + exit : '') +
      (frame.ready ? '  ·  Ready' : exit ? '  ·  Returning' : '');
    wrap.dataset.ready = frame.ready;
    wrap.dataset.pose = frame.pose;
    wrap.dataset.exit = exit ?? '';
    wrap.dataset.requests = frame.requests;
    wrap.dataset.steps = clock;
    line.textContent =
      log.lastElementChild?.textContent ??
      (bar.values.inlet === 'L'
        ? 'Blind · Can C leave before B flips D?'
        : 'Branch · Which exit will C take?');
  }
  function stop() {
    clearTimeout(timer);
    timer = null;
  }
  function pause() {
    stop();
    show();
  }
  function reset() {
    stop();
    begin();
    show();
  }
  function advance() {
    if (frame.ready) {
      clock = 0;
      log.replaceChildren();
    }
    const previous = frame;
    frame = session.step(frame.ready ? bar.values.inlet : undefined, bar.values.priority);
    const sentence = ++clock + ' · ' + describe(frame, previous);
    const entry = document.createElement('li');
    entry.textContent = sentence;
    log.append(entry);
    if (frame.ready) stop();
    show();
  }
  function play() {
    stop();
    timer = setTimeout(play, (kit ? 620 : 1000) / Number(bar.speed));
    advance();
  }
  function finish() {
    stop();
    for (let steps = 0; steps < 100; steps++) {
      advance();
      if (frame.ready) return;
    }
    throw Error('Room did not return to readiness');
  }
  controls.querySelector('[data-field=inlet]').addEventListener('change', show);
  show();
  return {
    pause,
    dispose() {
      stop();
      wrap.remove();
    },
  };
}
