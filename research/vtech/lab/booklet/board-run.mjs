// Adapt the placed board experiments to the same control and observation
// interface. Only these backends know how their input is admitted.
import {portFields} from './controls.mjs';
import {checkPlacement} from './library/physical-plan.mjs';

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

export function boardRun(node, input, mode, {builder, assembly}) {
  // Legacy callers may still supply the builder in their options.
  node = builder?.component ?? node;
  const {bench} = node;
  if (!bench?.open) throw Error('Missing bench contract for ' + node.id);
  const seeded = !node.inputs.length;
  const closed = !node.outputs.length;
  const physical = mode === 'physics';
  const width = assembly.circuit.instances.filter(i => i.component.probe?.binary).length;
  const format = (n) => n.toString(2).padStart(width, '0');
  let cut = false;

  function read(s) {
    const clock = physical ? s.current.time.toFixed(2) + ' s' : s.current.time + ' steps';
    const label = closed
      ? 'Lap ' + s.laps + ' · ' + (s.current.component ?? 'off track')
      : 'Run ' +
        s.laps +
        (s.status === 'ready' && s.exit != null
          ? ' · ' + (s.exit === -3 ? bench.final : 'exit ' + s.out)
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
        .filter((f) => f.id !== 'material' || bench.variableMass || !physical)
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
      const run = await bench.open({component: node, assembly, input, mode, cut, material});
      try {
        if (!cut) checkPlacement(node, run.exp);
      } catch (error) {
        run.dispose();
        throw error;
      }
      return {
        exp: run.exp,
        scene: {loop: closed, color: material === 'C' ? 0xde5728 : 0x029bb4},
        skinNote: seeded ? '' : skinNote,
        caption: bench.caption(material, physical),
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
