// Adapt the placed board experiments to the same control and observation
// interface. Only these backends know how their input is admitted.
import {portFields} from './controls.mjs';
import {makeCompact} from './compact/assembly.mjs';
import {createSimple} from './loop/simple.mjs';
import {passage} from './m08/board.mjs';
import {createLoop} from './loop/index.mjs';

const skinNote =
  'The exterior follows the kit guides and photos. Inside exposes the rocker. Colliders shows the surfaces used for contact. Dimensions are estimates.';
const outlet = ({site, out}) => (site ? 'B' : 'A') + '.' + (out ? 'right' : 'left');

export function boardProjection(exp) {
  return {
    exp,
    skinNote,
    read(bits, cursor, cross) {
      const poses = Array.from(bits, (b) => 1 - b)
        .reverse()
        .join('');
      return {
        current: exp.observation(bits, cross),
        data: {pose: 1 - bits[0], out: cross?.out ?? ''},
        text:
          poses +
          (cross
            ? ' · ' + outlet(cross) + ' → ' + (cursor < 0 ? 'exit ' + cursor : cursor ? 'B' : 'A')
            : ''),
      };
    },
  };
}

export function boardRun(kind, input, mode, {builder, assembly}) {
  const node = builder.component;
  const seeded = !node.inputs.length;
  const closed = !node.outputs.length;
  const physical = mode === 'physics';
  const counter = kind === 'counter';
  const compact = kind === 'loop';
  const width = assembly.parts?.filter((p) => p.kind === 'M-08 Bit').length;
  const format = (n) => n.toString(2).padStart(width, '0');
  const masses = {B: 0.002, C: 0.004};
  let cut = false;

  function caption(material) {
    if (seeded) return 'Closed circuit · the same marble crosses the lift inlet on each lap.';
    if (!closed)
      return 'B · normal marble. Gravity and contact determine the exit. Hinge and receiver dimensions are estimates.';
    if (!physical)
      return (
        'One ' + material + ' marble. Step through each named outlet. A lap ends at the funnel neck.'
      );
    if (counter)
      return 'Candidate · thirteen powered lifts. Stock fit open. Some mating surfaces overlap.';
    return (
      'One shared wheel · ' +
      masses[material] * 1000 +
      ' g marble. The Y guide, rim, mounts and wheel are experimental.'
    );
  }

  function read(s) {
    const clock = physical ? s.current.time.toFixed(2) + ' s' : s.current.time + ' steps';
    const label = closed
      ? 'Lap ' + s.laps + ' · ' + (s.current.component ?? 'off track')
      : 'Run ' +
        s.laps +
        (s.status === 'ready' && s.exit != null
          ? ' · ' + (s.exit === -3 ? (kind === 'dec' ? 'underflow' : 'overflow') : 'exit ' + s.out)
          : '');
    return {
      current: s.current,
      data: {
        drops: s.laps,
        laps: s.laps,
        pose: s.bit ?? '',
        word: s.bit ?? '',
        out: s.out ?? '',
        time: s.current.time,
        cut,
      },
      text:
        (seeded ? input : format(s.bit)) +
        ' · ' +
        label +
        ' · ' +
        clock +
        (s.reason ? ' · ' + s.reason : ''),
    };
  }

  function history(events) {
    const words = closed
      ? events.filter((e) => e.lap).map((e) => (seeded ? String(e.laps) : format(e.bit)))
      : [];
    const lines = events
      .slice(-60)
      .map((e) =>
        closed
          ? e.tick +
            '  ' +
            e.component +
            '.' +
            e.output +
            '  ' +
            (seeded ? e.material : e.bit) +
            (e.lap ? '  ↺' : '')
          : e.marble +
            '  ' +
            (e.crossings ?? [e]).map((x) => outlet(x) + ' @ ' + x.tick).join(' → ') +
            '  → ' +
            format(e.word ?? e.pose),
      );
    return {words, lines};
  }

  return {
    clock: physical ? {frequency: 960, step: 16, limit: 768} : {frequency: 4, step: 1, limit: 4},
    controls(reload) {
      // The single-pass and counter contact models use a fixed test body.
      // Only expose choices that the selected backend can actually run.
      const fields = portFields(node)
        .filter((f) => f.id !== 'material' || compact || !physical)
        .map((f) => ({...f, change: reload}));
      const toggle = () => {
        cut = !cut;
        reload();
      };
      return {
        fields,
        speed: {values: [0.25, 1, 2, 4, 8, 16, 32], value: closed && physical ? 8 : 1},
        extra: closed ? [{id: 'cut', label: 'Disconnect', invoke: toggle}] : [],
      };
    },
    actions() {
      return closed ? {cut: {label: cut ? 'Reconnect' : 'Disconnect', disabled: false}} : {};
    },
    async open({material = seeded ? input : 'B'}) {
      const run = seeded
        ? await createSimple({mode, cut, material, base: assembly, builder})
        : closed
          ? await createLoop({
              bit: input,
              mode,
              cut,
              counter,
              material,
              make: cut ? (counter ? undefined : makeCompact) : () => assembly,
              ...(compact && {mass: masses[material]}),
            })
          : await passage(kind, input, assembly);
      try {
        if (!cut) builder.check(run.exp);
      } catch (error) {
        run.dispose();
        throw error;
      }
      return {
        exp: run.exp,
        scene: {loop: closed, color: material === 'C' ? 0xde5728 : 0x029bb4},
        skinNote: seeded ? '' : skinNote,
        caption: caption(material),
        data: {material},
        start: run.drop,
        snapshot: run.snapshot,
        step: run.step,
        dispose: run.dispose,
        get events() {
          return run.events;
        },
        read,
        history,
      };
    },
  };
}
