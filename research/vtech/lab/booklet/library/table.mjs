import {transitionCases, isProgram} from '../../../../../src/transition-table.js';
export {isProgram, transitionCases, pendingSockets, stateReader} from '../../../../../src/transition-table.js';

// Original five-column projection for serialized booklet receipts.
export function transitionRows(node) {
  if (isProgram(node)) return [];
  const socket = ({port, token}) => port + ' · ' + token.material;
  return transitionCases(node, 'protocol').map((row) => [
    row.before,
    row.arrivals.length ? socket(row.arrivals[0]) : '∅',
    row.error
      ? 'outside protocol'
      : row.lap
        ? '↺ ' + row.arrivals[0].token.material
        : row.exits.map(socket).join(' + ') || (row.arrivals.length ? 'held' : '∅'),
    row.after ?? '–',
    row.error ? '–' : row.rounds,
  ]);
}

// An M row requires an explicit declaration and two matching observations.
// Keep the raw record for selection, including its original marble identity.
export function compactCases({probe}, cases) {
  const rows = cases.filter(r => !r.error && r.arrivals.length === 1);
  const groups = new Map();
  const key = r => JSON.stringify([
    r.arrivals[0].port, r.before, r.after, r.status, r.lap, r.exits.map(e => e.port),
    r.pending?.map(([p, ts]) => [p, ts.map(t => t.id === r.arrivals[0].token.id ? 'M' : t.material)]),
  ]);
  if (probe?.materialIndependent) {
    for (const row of rows) {
      const id = key(row);
      if (!groups.has(id)) groups.set(id, []);
      groups.get(id).push(row);
    }
  }
  return rows.flatMap(r => {
    const group = groups.size ? groups.get(key(r)) : null;
    const mono = group?.length === 2 &&
      new Set(group.map(i => i.arrivals[0].token.material)).size === 2 &&
      group.every(i => i.lap || (i.exits.length === 1 && i.exits[0].token.id === i.arrivals[0].token.id));
    if (mono && group[0] !== r) return [];
    const {port, token} = r.arrivals[0];
    const type = t => mono && t.id === token.id ? 'M' : t.material;
    const emitted = r.lap ? 'return (obs.): ' + type(token)
      : r.exits.map(e => e.port + ': ' + type(e.token)).join('; ') || '—';
    const pending = (r.pending ?? []).map(([p, ts]) => p + ': ' + ts.map(type).join(', '));
    const after = [r.after, ...pending].filter(v => v && v !== '–').join(' · ') || '—';
    return [{record: r, cells: [port + ': ' + type(token), r.before, after, emitted]}];
  });
}
