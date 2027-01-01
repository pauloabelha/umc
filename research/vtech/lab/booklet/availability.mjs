import {edition} from './library/editions.mjs';

// The builder supplies executable layers. A caption or a diagram alone
// cannot qualify a component for a physics run.
export function layersFor(layers) {
  const status = (layer) => (layer ? 'ready' : 'absent');
  return {
    source: status(layers.source),
    isa: status(layers.isa),
    umc: status(layers.umc),
    native: status(layers.native),
    physics: typeof layers.physics?.mount === 'function' ? 'candidate' : 'open',
  };
}

// The catalog can supply a publication profile. A component outside the
// catalog is equally inspectable, with its own limits and declared children.
const publication = node => node.presentation?.publication ?? edition(node.lessonId);

export function explainPhysics(component, candidate) {
  const links = new Map();
  const counts = {rooms: 0, roomRoutes: 0, boardWires: 0};
  let incomplete;
  function visit(parent, copies) {
    const templates = new Map();
    for (const child of parent.children) {
      const target = child.lessonId, spec = publication(child);
      if (target && target !== component.lessonId) {
        if (!links.has(target)) links.set(target, {target, count: 0, label: spec?.label ?? child.kind});
        links.get(target).count += copies;
      }
      if (spec?.template) {
        if (!templates.has(spec)) templates.set(spec, {node: child, count: 0});
        templates.get(spec).count += copies;
      } else if (!spec?.unit) visit(child, copies);
    }
    // Count all copies, expanding one example per declared template.
    for (const [spec, {node, count}] of templates) {
      counts.rooms += count;
      counts.roomRoutes += count * node.wires.length;
      counts.boardWires += count * node.outputs.length;
      incomplete ??= spec.incomplete;
      visit(node, count);
    }
  }
  visit(component, 1);
  const parts = Array.from(links.values(), ({target, count, label}) => ({
    target, count, label: count + ' × ' + label,
  }));
  const spec = publication(component);
  const caption = typeof spec?.note === 'function' ? spec.note(component) : spec?.note;
  const missing = candidate ? null : incomplete?.(counts);
  const reason = candidate ? undefined : missing?.reason ||
    component.limits || 'The physical connections need verification.';
  const note = candidate ? caption || component.limits || 'Stock geometry remains unverified.'
    : 'No connected physics assembly yet. ' + (missing?.note || reason);
  return {note, reason, parts, connections: component.wires.length, ...counts};
}
