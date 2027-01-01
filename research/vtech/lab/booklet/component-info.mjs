import {planChapter} from './library/optimize.mjs';
import {git} from './references.mjs';
// These are annotations supplied by the booklet and kit. They have no
// authority over the component's ports, children, routing or interpreter.
import {typeLabels} from './library/materials.mjs';
import {startAt} from '../../../../src/assembly.js';
import {mountView} from './mount-view.mjs';
import {isProgram} from './library/table.mjs';
import {vtech, stockLevels} from './library/vtech.mjs';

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
    mount: spec?.mount
      ? (host) =>
          mountView(host, {
            size: spec.size,
            name: spec.mountName,
            mounts: vtech.cubes,
            color: vtech.color,
            note: spec.mountNote,
            evaluate: (levels, kind) => spec.mount(node, levels, kind),
          })
      : null,
    load: node.probe?.load ? 'Initial load' : null,
    seed: node.probe?.load
      ? (material = 'B') => startAt(node, node.probe.load, {id: 'load', material})
      : null,
    horizon: isProgram(node)
      ? 'One round from the loaded program. A pending socket retains its marble.'
      : '',
    types: Object.values(typeLabels).join(', '),
    requestType: node.probe?.request,
    protocol: node.probe?.protocol,
    readiness: node.probe?.readiness,
  };
}

export function optimization(root) {
  const plan = planChapter(root);
  if (plan.protected) return {notes: [plan.protected]};
  const {after, removed, added, before, planned} = plan;
  const note = root.optimization?.note ??
    (after.kept.size && [...after.kept.values()].some((n) => n.optimization?.opaque)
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
