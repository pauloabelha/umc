// Tables are observations of the interpreter. A row can end on a complete
// lap, a quiet tray, or a quiescent room after the helper has returned.
import {startAt} from '../../../../../src/assembly.js';
const children = (s) => Object.values(s.children ?? {});
function states(s) {
  return [s, ...children(s).flatMap(states)];
}
const marbles = ['B', 'C'];
function variations(node) {
  const tray = ['Barrel', 'M-18'].includes(node.kind);
  const shared = node.kind === 'Shared bit';
  const paired = ['direct-fixed-counter', 'direct-bidirectional'].includes(node.id);
  const register = paired || node.id === 'direct-decjz';
  const bits = (s) =>
    states(s).filter((c) =>
      register
        ? c.id.endsWith('/D')
        : Number.isInteger(c.value) && (!shared || c.id.split('/').at(-1) === 'D'),
    );
  const result = [];
  const initial = node.initialState();
  if (tray) {
    const find = (s) => states(s).find((c) => c.id.endsWith('/tray'));
    for (const held of [null, ...marbles]) {
      const s = node.initialState();
      find(s).held = held ? [{material: held, id: 'prior'}] : [];
      result.push({s, read: (q) => find(q).held[0]?.material ?? 'empty', materials: marbles});
    }
  } else {
    const n = register ? 2 : bits(initial).length;
    for (let value = 0; value < 2 ** n; value++) {
      const s = node.initialState();
      bits(s).forEach((b, i) => (b.value = (value >> (paired ? i >> 1 : i)) & 1));
      const read = (q) =>
        bits(q)
          .filter((_, i) => !paired || i === 0 || i === 2)
          .map((b) => b.value)
          .reverse()
          .join('') || '–';
      result.push({s, read, materials: register || shared ? ['C'] : marbles});
    }
  }
  return result;
}
export function transitionRows(node) {
  const simple = node.lessonId === 'simple-loop';
  if (
    node.lessonId &&
    !node.lessonId.startsWith('direct-') &&
    !['barrel', 'merge', 'magnetic', 'simple-loop'].includes(node.lessonId)
  )
    return [];
  const rows = [];
  for (const {s, read, materials} of variations(node))
    for (const input of simple ? ['elevator.in'] : node.inputs)
      for (const m of materials) {
        const token = {id: 'visitor', material: m};
        let state = simple ? startAt(node, input, token) : s;
        const exits = [];
        let ready = false,
          lap = false,
          ticks = 0;
        const before = read(s);
        try {
          for (; ticks < 512 && !ready && !lap; ) {
            const r = node.step(ticks || simple ? {} : {[input]: [token]}, state);
            ticks++;
            for (const [name, tokens] of Object.entries(r.outputs))
              for (const marble of tokens) exits.push(name + ' · ' + marble.material);
            state = r.state;
            ready = r.ready;
            lap =
              !node.outputs.length &&
              r.paths.some((p) =>
                simple ? p.to === 'elevator.in' : p.to.startsWith('funnel.') && !p.to.endsWith('.drop'),
              );
          }
          if (!ready && !lap) throw Error('No boundary reached at ' + node.id);
          rows.push([
            before,
            input + ' · ' + m,
            lap ? '↺ ' + m : exits.join(' + ') || 'held',
            read(state),
            ticks,
          ]);
        } catch (err) {
          if (!/mixed pair/.test(err.message)) throw err;
          rows.push([before, input + ' · ' + m, 'outside protocol', '–', '–']);
        }
      }
  return rows;
}
