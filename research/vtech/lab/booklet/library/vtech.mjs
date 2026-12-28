import {modelEnvelope} from './envelope.mjs';
import {m03CollectorModel} from '../../m03-t10-model.mjs';
import {construction, pillars} from '../../../../../src/construction.js';
import {STOCK, colors} from '../../catalog.mjs';
import {checkLevels} from '../../../../../src/height.js';

const collector = m03CollectorModel();
const cubes = ['B-01', 'B-02', 'B-03', 'B-05'];
const bit = {
  size: [4, 3, 3],
  basis: 'Specified envelope. Measure both outlet centres, the intake, feet and clearance.',
  proposedDrop: 2,
  inletFace: 'up',
};
const wheel = {
  rise: 3,
  basis:
    '5423 Ultimate Set, steps 1-1 to 1-3. Five levels at discharge and two at intake. Verify wheel clearance.',
};
const profiles = {
  'M-08 Bit': bit,
  FerryElevator: wheel,
  'M-03': {basis: 'Measure bowl rim, outlet and bottom mount.'},
  'M-08 funnel': {basis: 'Measure the rim, neck and overlap with the rocker.'},
  'Beveled seam': {basis: 'Experimental seam. No stock connector identified.'},
  StraightTrack: {basis: 'Match track length and tongue pitch to the installed span.'},
  Ramp: {basis: 'Measure rise and run for this slope.'},
  Curve90: {basis: 'Match this bend radius to a stock turn.'},
};
function profile(node) {
  const stock = STOCK[node.kind];
  const spec =
    profiles[node.kind] ??
    (stock
      ? {size: stock.size, basis: 'Inferred from VTech ' + stock.source + '. Socket fit remains open.'}
      : null);
  if (!spec) return null;
  const offsets = {};
  if (spec === wheel) Object.assign(offsets, {in: 0, out: wheel.rise});
  // A requested envelope does not establish a drop. Keep -2 a hypothesis.
  if (stock)
    for (const [key, p] of stock.ports) {
      const alias = node.kind === 'M-56' ? ({out: 'control', drop: 'helper'}[key] ?? key) : key;
      offsets[alias] = p[1];
    }
  const candidate = node.kind === 'M-03' ? collector : node.placement?.component;
  if (!spec.size && candidate)
    return {
      ...spec,
      id: node.id,
      heights: offsets,
      size: modelEnvelope(candidate),
      basis:
        spec.basis +
        ' Grid reservation from simulated surfaces at the provisional 40 mm pitch. Stock dimensions open.',
    };
  return {...spec, id: node.id, heights: offsets};
}
export const vtech = {cubes, profile, color: (kind) => colors[STOCK[kind].color]};

export const stockLevels = (node) => checkLevels(node, vtech);

// Assembly 3-16, 3-19 and 3-21 put the M-08 above columns B6 and B8.
// Keep the two-pitch centre spacing. Registration of the extra clearance
// column within the requested 4-wide envelope is still a design choice.
export function bitMount(node, levels, kind = 'B-01') {
  if (node.kind !== 'M-08 Bit') throw Error('Expected a Bit');
  const origin = [0, levels, 0];
  const part = {
    ...profile(node),
    feet: [
      [0, 0, 1],
      [2, 0, 1],
    ],
  };
  const supports = pillars(vtech, part, origin, 0, () => kind);
  const site = {...vtech, profile: () => part};
  const layout = construction(node, site, {[node.id]: {origin}}, supports);
  return {supports, layout};
}
