// Only the camera tools live in the stage. Moving a control preserves its
// handler, and opening a panel never creates a second simulator.
function disclosure(className, title, ...nodes) {
  const panel = document.createElement('details');
  panel.className = className;
  const label = document.createElement('summary');
  label.textContent = title;
  panel.append(label, ...nodes);
  return panel;
}
export function stageWithTools(stage, ...tools) {
  const frame = document.createElement('div');
  frame.className = 'stage-wrap';
  const options = document.createElement('div');
  options.className = 'view-options';
  options.append(...tools);
  frame.append(stage, disclosure('view-tools', 'View', options));
  return frame;
}
export const observations = (...items) => disclosure('observations', 'Run details', ...items);
