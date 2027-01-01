// Prepare once per worker. Each job scans a row, returning only a count and its best layout.
import {readFileSync} from 'node:fs';
import {cycleLiftBound, liftPlan} from '../../../../../src/mechanics/height-plan.js';

export function prepare({joinOffsets}) {
  const {proof} = JSON.parse(readFileSync(new URL('./evidence/height.json', import.meta.url)));
  const options = {liftHeight: proof.wheelGain};
  const edges = proof.before.map(({id, from, to, startHeight, endHeight}) => ({
    id,
    from: {component: from.split('.')[0], height: startHeight},
    to: {component: to.split('.')[0], height: endHeight},
    minDrop: id === 'wire-Y-Lexit' ? 0 : 0.005,
    powered: id !== 'wire-Y-Lexit',
  }));
  const cycle = ['wire-J-out', 'wire-X-1', 'wire-Y-Lexit'].map(id => edges.find(e => e.id === id));
  const {lifts} = cycleLiftBound(cycle, options);
  const joinBase = cycle.at(-1).to.height;

  return X => {
    let count = 0, best = null;
    for (const J of joinOffsets) {
      const plan = liftPlan(edges, {X, Y: 0, J}, options);
      if (!plan.feasible || plan.total !== lifts) continue;
      count++;
      if (!best || plan.minSlack > best.minSlack) {
        best = {
          baseY: X, yOffset: -X, joinHeight: joinBase + J,
          lifts, minSlack: plan.minSlack,
          allocation: Object.fromEntries(plan.rows.map(r => [r.id, r.lifts])),
        };
      }
    }
    return {count, best};
  };
}
