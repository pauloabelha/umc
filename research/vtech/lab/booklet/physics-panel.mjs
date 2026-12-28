import {componentFigure} from './component-figure.mjs';

function element(tag, text, className) {
  const node = document.createElement(tag);
  if (text) node.textContent = text;
  if (className) node.className = className;
  return node;
}

// Links open the selected child's own experiment. No child world supplies
// observations or a completion result for an unplaced parent.
export function physicsPanel(lesson, {openChild, inspect, name}) {
  const {parts, note, reason} = lesson.evidence();
  const inventory = element('div', '', 'inventory');
  inventory.append(element('p', note, 'caption'));
  if (parts.length) {
    const links = element('div', '', 'part-links');
    for (const {label, target} of parts) {
      const link = element('button', label);
      link.onclick = () => openChild(target);
      links.append(link);
    }
    inventory.append(links);
  }
  if (!lesson.layers.physics.missing) return inventory;

  const panel = element('section', '', 'assembly-plan');
  const stage = element('div', '', 'assembly-window');
  stage.append(
    element('p', 'Component interface', 'eyebrow'),
    componentFigure(lesson.component),
    element('p', reason, 'assembly-reason'),
  );
  const actions = element('div', '', 'bar assembly-actions');
  const [first] = parts;
  if (first) {
    const child = element('button', name(first.target) + ' physics →', 'primary');
    child.onclick = () => openChild(first.target);
    actions.append(child);
  }
  const wiring = element('button', 'Inspect fixed wiring');
  wiring.onclick = inspect;
  actions.append(wiring);
  const details = element('details', '', 'observations');
  details.append(element('summary', 'Assembly details'), inventory);
  panel.append(stage, actions, details);
  return panel;
}
