import {Component} from '../../../../src/component.js';

// A session offers actions and finite choices. Only its owner knows how to
// admit a request, advance time or decide when another request is legal.
export function portFields(component) {
  const {inputs, inputTypes, inletLabels, typeLabels} = Component.describe(component);
  if (!inputs.length) return [];
  const options = (values, labels) => values.map((value) => ({value, label: labels?.[value] ?? value}));
  const types = [...new Set(inputs.flatMap((port) => inputTypes[port]))];
  return [
    {id: 'inlet', label: 'Inlet', options: options(inputs, inletLabels)},
    {id: 'material', label: 'Type', options: options(types, typeLabels), inputTypes},
  ];
}

// In the inspector, each inlet has its own optional arrival and its own alphabet.
export function arrivalFields(component, {inlet, material} = {}) {
  const {inputs, inputTypes, probe} = Component.describe(component);
  const selected = inputs.includes(inlet) ? inlet : inputs[0];
  return inputs.map(port => {
    const types = inputTypes[port];
    const preferred = probe?.request ?? material;
    const initial = types.includes(preferred) ? preferred : types[0];
    return {
      id: port,
      label: port,
      value: port === selected ? initial : '',
      options: [{label: '∅', value: ''}, ...types.map(value => ({value, label: value}))],
    };
  });
}

const primary = {running: 'pause', paused: 'resume', prepare: 'prepare'};
const names = {
  run: 'Run',
  prepare: 'Prepare',
  pause: 'Pause',
  resume: 'Resume',
  step: 'Step',
  reset: 'Reset',
};

export function playback(host, model) {
  const {fields = [], extra = [], speed, ids = {}} = model;
  const inputTypes = fields.find(field => field.id === 'material')?.inputTypes;
  let current;
  host.replaceChildren();
  host.classList.add('playback', 'bar');
  const add = (tag, parent = host) => {
    const el = document.createElement(tag);
    parent.append(el);
    return el;
  };
  const choices = add('div');
  choices.className = 'playback-fields';
  const selectors = new Map();
  for (const field of fields) {
    const label = add('label', choices);
    label.textContent = field.label;
    label.hidden = field.options.length === 1;
    const select = add('select', label);
    select.dataset.field = field.id;
    select.setAttribute('aria-label', field.label);
    for (const {value, label} of field.options)
      select.append(new Option(label, value, false, value === field.value));
    select.onchange = () => {
      if (inputTypes && field.id === 'inlet') update(current);
      field.change?.(select.value);
    };
    selectors.set(field.id, select);
  }
  choices.hidden = fields.every((field) => field.options.length === 1);
  const values = () => Object.fromEntries([...selectors].map(([id, s]) => [id, s.value]));
  function button(id, invoke) {
    const b = add('button');
    b.type = 'button';
    if (ids[id]) b.id = ids[id];
    b.dataset.action = id;
    b.textContent = names[id] ?? '';
    b.onclick = () => invoke(values());
    return b;
  }
  let action;
  const main = button('run', (v) => model[action](v));
  main.className = 'primary';
  const step = model.step && button('step', model.step);
  const reset = model.reset && button('reset', model.reset);

  let rate;
  if (speed) {
    rate = add('select');
    rate.setAttribute('aria-label', 'Simulation speed');
    if (ids.speed) rate.id = ids.speed;
    for (const n of speed.values)
      rate.append(
        new Option(speed.format?.(n) ?? (n === 'max' ? 'Max' : n + '×'), n, false, n === speed.value),
      );
  }

  // Advanced actions belong to the session. The four primary controls
  // stay in the same order and position for every runnable component.
  const more = extra.length ? add('details') : null;
  let actions;
  if (more) {
    more.className = 'more-actions';
    const summary = add('summary', more);
    summary.textContent = '•••';
    summary.setAttribute('aria-label', 'More controls');
    actions = add('div', more);
    more.onkeydown = (event) => {
      if (event.key === 'Escape') {
        more.open = false;
        summary.focus();
      }
    };
    more.onfocusout = (event) => {
      if (!more.contains(event.relatedTarget)) more.open = false;
    };
  }
  const others = extra.map((item) => {
    const b = button(item.id, (values) => {
      more.open = false;
      item.invoke(values);
    });
    actions.append(b);
    return [item, b];
  });

  // Keep focus and the user's selection across frames. A new admission
  // constraint may invalidate a choice, but must never submit its replacement.
  function update(next = {}) {
    current = next;
    const {
      phase = 'ready', canRun = true, canStep = true,
      fields: limits = {}, extra: changes = {}, admissions,
    } = next;
    const locked = phase === 'loading' || phase === 'failed';
    const editable = phase === 'ready' || phase === 'complete';
    // An inlet and a material form one request. Intersect declared types
    // with the live pairs before selecting an inlet, then its material.
    const ready = admissions && new Map();
    if (ready) for (const {port, material} of admissions) {
      if (!ready.has(port)) ready.set(port, new Set());
      ready.get(port).add(material);
    }
    const accepts = (port, material) =>
      (!limits.material?.allowed || limits.material.allowed.includes(material)) &&
      (!ready || ready.get(port)?.has(material));
    function compatible(id, value) {
      if (!inputTypes || !selectors.has('inlet')) return true;
      if (id === 'inlet') return inputTypes[value].some(m => accepts(value, m));
      if (id !== 'material') return true;
      const port = selectors.get('inlet').value;
      return inputTypes[port]?.includes(value) && accepts(port, value);
    }
    let valid = true;
    for (const [id, s] of selectors) {
      const {disabled = !editable, allowed} = limits[id] ?? {};
      s.disabled = locked || disabled;
      for (const opt of s.options) {
        const excluded = (!!allowed && !allowed.includes(opt.value)) || !compatible(id, opt.value);
        if (opt.disabled !== excluded) opt.disabled = excluded;
      }
      if (s.selectedOptions[0]?.disabled || s.selectedIndex === -1)
        s.selectedIndex = [...s.options].findIndex((o) => !o.disabled);
      if (s.selectedIndex === -1) valid = false;
    }
    action = primary[phase] ?? 'run';
    if (main.dataset.action !== action) main.dataset.action = action;
    if (main.textContent !== names[action]) main.textContent = names[action];
    main.disabled = locked || !model[action] || !canRun || (action === 'run' && !valid);
    if (step) step.disabled = locked || !canStep || (editable && !valid);
    if (reset) reset.disabled = phase === 'loading';
    for (const [item, b] of others) {
      const {label = item.label, disabled = locked, hidden = false} = changes[item.id] ?? {};
      if (b.textContent !== label) b.textContent = label;
      b.hidden = hidden;
      b.disabled = phase === 'loading' || disabled;
    }
    if (more) more.hidden = others.every(([, b]) => b.hidden);
  }
  update();
  return {
    update,
    get values() {
      return values();
    },
    get speed() {
      return rate?.value;
    },
  };
}
