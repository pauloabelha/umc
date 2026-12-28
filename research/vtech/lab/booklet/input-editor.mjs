// The selected input tuple is the single source of truth. Clicking a bit
// chooses another admitted input and invokes the real reset/compile path.
export function editInput(lesson, input, index, newValue) {
  const next = input.slice();
  next[index] = newValue;
  return lesson.inputs.findIndex((candidate) => candidate.every((v, i) => v === next[i]));
}
export function renderInputEditor(el, fields, lesson, input, onChange) {
  el.replaceChildren();
  for (const field of fields) {
    const group = document.createElement('div');
    group.className = 'input-group';
    const label = document.createElement('span');
    label.className = 'input-label';
    label.textContent = field.name;
    group.append(label);
    for (let i = field.width - 1; i >= 0; i--) {
      const val = (input[field.index] >> i) & 1,
        b = document.createElement('button');
      b.className = 'input-bit';
      const name = field.bitNames?.[i] ?? field.name + (field.width > 1 ? ' ' + i : '');
      b.dataset.inputBit = `${field.index}:${i}`;
      b.setAttribute('aria-label', `Toggle input bit ${name} (currently ${val})`);
      b.setAttribute('aria-pressed', String(!!val));
      b.textContent = val;
      const next = input[field.index] ^ (1 << i);
      b.disabled = editInput(lesson, input, field.index, next) < 0;
      b.onclick = () => onChange(editInput(lesson, input, field.index, next));
      group.append(b);
    }
    el.append(group);
  }
}
