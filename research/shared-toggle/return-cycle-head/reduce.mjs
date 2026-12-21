import fs from 'node:fs';
import crypto from 'node:crypto';
const root = new URL('.', import.meta.url);
const read = path => fs.readFileSync(new URL(path, root), 'utf8');
const base = JSON.parse(read('research/shared-toggle/one-arm/summary.json'));
const groups = {};
const maxima = [-Infinity, -Infinity];
const restored = [];
for (const group of ['1920-0', '1920-1', '960-0', '960-1']) {
  for (const line of read(group + '.jsonl').trimEnd().split('\n')) {
    const row = JSON.parse(line);
    for (const call of row.calls) {
      // Strip only our added observer field, including in negative controls.
      const observations = call.hits.map(h => h.outs.map(o => {
        const data = o.energy;
        delete o.energy;
        return data;
      }));
      if (row.cut || call.label !== 'T') continue;
      const prefix = call.hits.slice(0, 3).map(h => h.inlet).join(' ');
      if (prefix !== 'YA ZB YA') throw Error('unexpected prefix: ' + prefix);
      groups[group] = (groups[group] ?? 0) + 1;
      for (const i of [0, 1]) {
        const hit = call.hits[i];
        if (hit.outs.length !== 1 || hit.outs[0].name !== 'common' ||
            observations[i][0]?.length !== 2) throw Error('unexpected receiver');
        for (const [height, v, w] of observations[i][0]) {
          const speed = Math.hypot(...v), spin = Math.hypot(...w);
          const head = height + (speed ** 2 + (.011 * spin) ** 2) / (2 * 9.81);
          maxima[i] = Math.max(maxima[i], head);
        }
      }
    }
    restored.push(JSON.stringify(row));
  }
}
const sha = crypto.createHash('sha256').update(restored.join('\n') + '\n').digest('hex');
if (sha !== base.sha256 || Object.values(groups).some(n => n !== 32)) {
  throw Error('baseline or groups disagree: ' + sha + ' ' + JSON.stringify(groups));
}
const bound = zEntryM => zEntryM + .073 - maxima[0] - maxima[1];
console.log(JSON.stringify({
  traceSha256: sha, groups, legOrder: ['YA.common→ZB', 'ZB.common→YA'],
  outletUpperHeadM: maxima, requiredAdditionalHeadM: bound(.26),
  fixedOutletSensitivityAt150Mm: bound(.15)
}, null, 2));
