import {modelEnvelope, modelPitch} from './envelope.mjs';
import {drops, wheelRise, proposedFall} from '../compact/drops.mjs';
import {m03CollectorModel} from '../../m03-t10-model.mjs';
import {construction, pillars} from '../../../../../src/construction.js';
import {STOCK, colors} from '../../catalog.mjs';
import {checkLevels} from '../../../../../src/height.js';

const collector = m03CollectorModel();
const cubes = ['B-01', 'B-02', 'B-03', 'B-05'];
const bit = {
  mount: bitMount,
  mountName: 'M-08',
  mountNote:
    'Proposed side view. The outline reserves space. Two mounting columns follow B6 and B8 in step 3-21. Check the feet and overhang on the kit. This changes the construction plan only.',
  size: [4, 3, 3],
  basis: 'Specified envelope. Measure both outlet centres, the intake, feet and clearance.',
  proposedDrop: proposedFall,
  inletFace: 'up',
};
const wheel = {
  rise: wheelRise,
  basis:
    '5423 Ultimate Set, steps 2-2, 2-7 and 2-10. Five levels at discharge and two at intake. Verify wheel clearance.',
};
const profiles = {
  'M-08 Bit': bit,
  FerryElevator: wheel,
  'M-03': {model: collector, basis: 'Measure bowl rim, outlet and bottom mount.'},
  'M-08 funnel': {basis: 'Measure the rim, neck and overlap with the rocker.'},
  'Passive Y': {
    basis:
      'Custom two-inlet fixture. The guide, connector and supports have no verified stock equivalents.',
  },
  'Y collector': {basis: 'Level two-arm guide. No matching stock junction has been verified.'},
  'Support cube': {basis: 'One colored block per level. Check the stud and socket spacing.'},
  'Mounting seat': {basis: 'Proposed fixture below one level. Check foot contact and clearance.'},
  'Beveled seam': {basis: 'Experimental seam. No stock connector identified.'},
  StraightTrack: {basis: 'Match track length and tongue pitch to the installed span.'},
  Ramp: {basis: 'Measure rise and run for this slope.'},
  Curve90: {basis: 'Match this bend radius to a stock turn.'},
};
// The drop catalogue gives the route in width, depth, height. A mounted
// channel can extend farther, so reserve its simulated shell separately.
function dropProfile(node, candidate, drop) {
  const [width, depth, height] = drop.envelope;
  const route = drop.envelope.join(' × ');
  const shell = candidate
    ? `Grid includes the simulated walls at ${modelPitch(candidate) * 1000} mm pitch. `
    : '';
  return {
    id: node.id,
    partId: drop.id,
    heights: {in: drop.fall, out: 0},
    size: candidate ? modelEnvelope(candidate) : [width, height, depth],
    basis: `${drop.id} · ${drop.source}. Route ${route} (width × depth × height) with a fall of ${drop.fall}. ${shell}Measure the shell and clips.`,
  };
}

function profile(node) {
  // A bare kit query may use a catalog key. A component's display name
  // cannot grant a mounting, a part number or a drop.
  const key = node.stockProfile ?? (node.describe ? undefined : node.kind);
  const stock = Object.hasOwn(STOCK, key) ? STOCK[key] : undefined;
  const entry = Object.hasOwn(profiles, key) ? profiles[key] : undefined;
  const candidate = entry?.model ?? node.placement?.component;
  const {dropLeaf, dimensions} = candidate?.evidence ?? {};
  // Keep one nominal span for each part, including unplaced device
  // graphs. An installed collider can require a larger reservation.
  const dropId = dropLeaf ?? key;
  const drop = drops.find((d) => d.id === dropId);
  if (drop) return dropProfile(node, candidate, drop);
  if (dropLeaf) throw Error('Unknown drop ' + dropLeaf);
  const spec =
    entry ??
    (stock
      ? {size: stock.size, basis: 'Inferred from VTech ' + stock.source + '. Socket fit remains open.'}
      : null);
  if (!spec) return null;
  const offsets = {};
  if (spec === wheel && candidate && !dimensions?.riseLevels)
    return {
      id: node.id,
      size: modelEnvelope(candidate),
      heights: {},
      basis:
        'Reference wheel. The simulated rise is ' +
        Math.round(-1000 * dimensions.drop) +
        ' mm. Its sockets have no measured stock levels.',
    };
  if (spec === wheel) Object.assign(offsets, {in: 0, out: wheel.rise});
  if (dimensions?.cubePitch && candidate.elevation === 'level')
    for (const port of Object.keys(candidate.ports)) offsets[port] = 0;
  // A requested envelope does not establish a drop. Keep -2 a hypothesis.
  if (stock)
    for (const [key, p] of stock.ports) {
      const alias = node.stockAliases?.[key] ?? key;
      offsets[alias] = p[1];
    }
  if (!spec.size && candidate)
    return {
      ...spec,
      id: node.id,
      ...(dimensions?.partId ? {partId: dimensions.partId} : {}),
      heights: offsets,
      size: modelEnvelope(candidate),
      basis: `${dimensions?.partId ? dimensions.partId + ' · ' : ''}${spec.basis} Simulated surfaces at a provisional ${modelPitch(candidate) * 1000} mm pitch. Stock dimensions open.`,
    };
  return {...spec, id: node.id, heights: offsets};
}
export const vtech = {cubes, profile, color: (kind) => colors[STOCK[kind].color]};

export const stockLevels = (node) => checkLevels(node, vtech);

// Assembly 3-16, 3-19 and 3-21 put the M-08 above columns B6 and B8.
// Keep the two-pitch centre spacing. Registration of the extra clearance
// column within the requested 4-wide envelope is still a design choice.
export function bitMount(node, levels, kind = 'B-01') {
  if (profile(node)?.mount !== bitMount) throw Error('Expected a Bit');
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
