import {planChapter} from './library/optimize.mjs';
import {git} from './references.mjs';
// These are annotations supplied by the booklet and kit. They have no
// authority over the component's ports, children, routing or interpreter.
import {typeLabels} from './library/materials.mjs';
import {startAt} from '../../../../src/assembly.js';
import {mountView} from './mount-view.mjs';
import {isProgram, controlOnly} from './library/table.mjs';
import {vtech, stockLevels, bitMount} from './library/vtech.mjs';

export function annotations(node) {
  const spec = vtech.profile(node);
  const facts = [];
  if (spec) {
    const size = spec.size;
    facts.push([
      'Grid',
      size
        ? [size[0], size[2], size[1]].join(' × ') + ' cubes · width × depth × height'
        : 'Envelope open',
    ]);
    if (spec.inletFace === 'up')
      facts.push(['Feed', 'Downward outlet in the cell directly above the inlet.']);
    if (spec.proposedDrop)
      facts.push([
        'Drop',
        '−' + spec.proposedDrop + ' levels proposed. Measure port centres before wiring.',
      ]);
    if (spec.rise) facts.push(['Lift', '+' + spec.rise + ' levels']);
    facts.push(['Basis', spec.basis]);
  }
  if (!isProgram(node) && node.wires.length) {
    const levels = stockLevels(node);
    facts.push([
      'Grid wiring',
      levels.status === 'open'
        ? levels.open.length + ' unresolved height connections.'
        : levels.status === 'inconsistent'
          ? 'Height conflict'
          : 'Relative levels balance.',
    ]);
  }
  if (node.inputs.length || node.outputs.length)
    facts.push(['Mounting', 'One colored 1 × 1 × 1 cube per raised level under each mounting point.']);
  return {
    facts,
    mount:
      node.kind === 'M-08 Bit'
        ? (host) =>
            mountView(host, {
              size: spec.size,
              name: 'M-08',
              mounts: vtech.cubes,
              color: vtech.color,
              note: 'Proposed side view. The outline reserves space. Two mounting columns follow B6 and B8 in step 3-21. Check the feet and overhang on the kit. This changes the construction plan only.',
              evaluate: (levels, kind) => bitMount(node, levels, kind),
            })
        : null,
    load: node.lessonId === 'simple-loop' ? 'Initial load' : null,
    seed:
      node.lessonId === 'simple-loop'
        ? (material = 'B') => startAt(node, 'elevator.in', {id: 'wheel', material})
        : null,
    horizon: isProgram(node)
      ? 'One round from the loaded program. A pending socket retains its marble.'
      : '',
    types: Object.values(typeLabels).join(', '),
    requestType: controlOnly(node) ? 'C' : undefined,
    protocol: controlOnly(node)
      ? 'Only one C at a time may request an operation. Each room keeps a B helper. External B and simultaneous arrivals are probes outside this protocol.'
      : null,
    readiness:
      node.kind === 'Shared bit'
        ? 'B is back in the barrel and both phase levers have returned to 1.'
        : null,
  };
}

export function optimization(root, id) {
  const plan = planChapter(root, id);
  if (plan.protected)
    return id === 'direct-shared'
      ? {
          title: 'Four returns · 58 wheels → 19',
          notes: [
            'Both layouts keep separate paths for C and B. The prototype raises each marble three levels per wheel. C and H use four wheels each, S0 uses six and S1 uses five.',
            'The ordered exits and the ready state agree in the semantic model. The time between arrivals changes. In physics the barrel can lose a marble.',
          ],
        }
      : {notes: [plan.protected]};
  const {after, removed, added, before, planned} = plan;
  const note =
    {
      'direct-loop':
        'Both arms feed the same wheel. It raises the marble three levels. A T-08 drops one on the way back. This is the candidate running above.',
      'simple-loop':
        'The lift inlet marks a completed lap. A three-level lift needs three levels of descent. The installed model uses a separate 60 mm rise and ramp.',
      'direct-counter':
        'One lift after B can feed the lift shared with A. This assumes two levels per stage and level joins. The simulator still runs the thirteen-wheel reference.',
    }[id] ??
    (after.kept.size && [...after.kept.values()].some((n) => n.kind === 'Shared bit')
      ? 'Only inter-room paths change. Shared rooms keep all their internal parts. Mounting heights remain open.'
      : 'Direct logical wires need no transport components. The installed tracks still guide the physical marble.');
  return {
    title:
      planned === null
        ? 'Transport components · ' + removed + ' → ' + added
        : 'Powered lifts · ' + before + ' → ' + planned,
    notes: [
      note,
      'One travelling marble at a time. The same marble reaches the same next inlet or exit. Travel times can change.',
    ],
    routes: after.routes.map(({from, to, path}) =>
      [from, ...path.map((key) => after.pass.get(key).kind), to].join(' → '),
    ),
    href: git + 'research/vtech/lab/booklet/compact/README.md',
  };
}
