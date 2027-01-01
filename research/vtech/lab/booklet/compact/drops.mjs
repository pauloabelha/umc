// Straight descending rails. Span counts the empty grid squares BETWEEN
// mounting cubes. The descent in levels is a port difference. A steel rule
// is still needed for the overall shell, clips, wall clearance and pitch.
import {Component} from '../../../../../src/component.js';
import {ramp} from '../../../../../src/components/ramp.js';

// The fall includes the collector. Only the lift's level difference
// follows from the guide. Neither is a measured height in metres.
export const wheelRise = 3,
  proposedFall = 2;
export const drops = Object.freeze(
  [
    {id: 'T-08', span: 1, fall: 1, source: '5423 step 3-2 and 5194 step 1-2'},
    {id: 'T-15', span: 3, fall: 2, source: '5194 steps 3-6, 3-7 and 3-9'},
    {id: 'T-12', span: 4, fall: 5, source: '5423 step 3-20'},
  ].map((p) => Object.freeze({...p, envelope: Object.freeze([p.span, 1, p.fall + 1])})),
);

export function dropTrack(id, pitch) {
  const spec = drops.find((p) => p.id === id);
  if (!spec || !Number.isFinite(pitch) || pitch <= 0) throw Error('Unknown drop or pitch');
  const c = ramp({length: spec.span * pitch, drop: spec.fall * pitch});
  return new Component({
    ...c,
    presentation: {
      ...c.presentation,
      transport: {
        source: 'research/vtech/lab/booklet/compact/drops.mjs',
        transition: spec.id + ' carries the same marble downhill to the outlet.',
      },
    },
    evidence: {
      ...c.evidence,
      dimensions: {...c.evidence.dimensions, cubePitch: pitch},
      source: spec.source,
      dropLeaf: spec.id,
      scope:
        'Fixed port offsets estimated from the manual. Channel, clearance and connectors unmeasured.',
    },
  });
}
