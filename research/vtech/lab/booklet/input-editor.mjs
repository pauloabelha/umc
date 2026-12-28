// The selected input tuple is the single source of truth. Clicking a bit
// chooses another admitted input and invokes the real reset/compile path.
const labels = {
  bit: ['A'],
  loop: ['Laps'],
  not: ['A'],
  and: ['A', 'B'],
  or: ['A', 'B'],
  nand: ['A', 'B'],
  if: ['A'],
  adder: ['A', 'B'],
  jump: ['X'],
  inc: ['N'],
  dec: ['N'],
  decjz: ['N'],
};
export function inputModel(lesson) {
  return lesson.inputs[0].map((value, index) => {
    const domain = [...new Set(lesson.inputs.map((a) => a[index]))];
    if (typeof value === 'string') return {index, kind: 'choice', name: 'Operation', domain};
    return {
      index,
      kind: 'bits',
      name: lesson.direct
        ? domain.length <= 2
          ? lesson.direct === 'shared'
            ? 'D'
            : 'A'
          : 'BA'
        : (labels[lesson.id]?.[index] ?? 'Input ' + (index + 1)),
      width: Math.max(1, Math.ceil(Math.log2(Math.max(...domain) + 1))),
      domain,
    };
  });
}
export function editInput(lesson, input, index, newValue) {
  const next = input.slice();
  next[index] = newValue;
  return lesson.inputs.findIndex((candidate) => candidate.every((v, i) => v === next[i]));
}
export function renderInputEditor(el, lesson, input, onChange) {
  el.replaceChildren();
  for (const field of inputModel(lesson)) {
    const group = document.createElement('div');
    group.className = 'input-group';
    const label = document.createElement('span');
    label.className = 'input-label';
    label.textContent = field.name;
    group.append(label);
    if (field.kind === 'choice') {
      for (const value of field.domain) {
        const b = document.createElement('button');
        b.textContent = value.toUpperCase();
        b.setAttribute('aria-pressed', String(value === input[field.index]));
        b.onclick = () => onChange(editInput(lesson, input, field.index, value));
        group.append(b);
      }
    } else {
      for (let i = field.width - 1; i >= 0; i--) {
        const val = (input[field.index] >> i) & 1,
          b = document.createElement('button');
        b.className = 'input-bit';
        const name =
          lesson.direct && field.width === 2
            ? i === 1
              ? 'B'
              : 'A'
            : field.name + (field.width > 1 ? ' ' + i : '');
        b.dataset.inputBit = `${field.index}:${i}`;
        b.setAttribute('aria-label', `Toggle input bit ${name} (currently ${val})`);
        b.setAttribute('aria-pressed', String(!!val));
        b.textContent = val;
        const next = input[field.index] ^ (1 << i);
        b.disabled = editInput(lesson, input, field.index, next) < 0;
        b.onclick = () => onChange(editInput(lesson, input, field.index, next));
        group.append(b);
      }
    }
    el.append(group);
  }
}
