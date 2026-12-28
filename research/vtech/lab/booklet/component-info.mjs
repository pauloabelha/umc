// These are annotations supplied by the booklet and kit. They have no
// authority over the component's ports, children, routing or interpreter.
import {startAt} from '../../../../src/assembly.js';
import {mountView} from './mount-view.mjs';
import {isProgram, controlOnly} from './library/table.mjs';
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
    mount: node.kind === 'M-08 Bit' ? mountView : null,
    load: node.lessonId === 'simple-loop' ? 'Load wheel' : null,
    seed:
      node.lessonId === 'simple-loop'
        ? (material = 'B') => startAt(node, 'elevator.in', {id: 'wheel', material})
        : null,
    horizon: isProgram(node)
      ? 'One round from the loaded program. A pending socket retains its marble.'
      : '',
    control: controlOnly(node),
    readiness:
      node.kind === 'Shared bit'
        ? 'B is back in the barrel and both phase levers have returned to 1.'
        : null,
  };
}
