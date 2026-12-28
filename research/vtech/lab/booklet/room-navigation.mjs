// Read-only cameras. A cutaway hides other subassemblies, never their
// contacts. Tapping a marble selects its actual position in the same world.
export function roomNavigation(frame, scene, onView) {
  const bar = document.createElement('nav'),
    caption = document.createElement('p');
  bar.className = 'room-lens';
  bar.setAttribute('aria-label', 'Component sections');
  caption.className = 'room-choice';
  frame.querySelector('.view-options').prepend(bar, caption);
  const buttons = new Map();
  function add(parent, text, fn) {
    const b = document.createElement('button');
    b.type = 'button';
    b.textContent = text;
    b.onclick = fn;
    parent.append(b);
    return b;
  }
  const {byName, entry, shortNames, coreNote} = scene.scope;
  const select = document.createElement('select');
  select.setAttribute('aria-label', 'Powered return');
  select.append(new Option('Returns', ''));
  const live = document.createElement('div');
  live.className = 'room-live';
  const markers = new Map();
  let last, selected;
  function show(key) {
    const info = byName.get(key);
    for (const [id, button] of buttons) button.setAttribute('aria-pressed', String(key === id));
    select.value = info?.material ? key : '';
    select.dataset.current = String(!!select.value);
    caption.textContent =
      key === 'core'
        ? coreNote
        : (info?.note ?? 'Complete installation. Select a part to see it up close.');
    selected = key;
  }
  function go(key) {
    onView();
    scene.section(key);
    show(key);
  }
  buttons.set(
    'core',
    add(bar, 'Core', () => go('core')),
  );
  for (const {key, name, material} of byName.values()) {
    if (material) select.append(new Option(name, key));
    else
      buttons.set(
        key,
        add(bar, name, () => go(key)),
      );
  }
  select.onchange = () => go(select.value || entry);
  bar.append(select);
  buttons.set(
    'all',
    add(bar, 'All tracks', () => go(selected === 'all' ? entry : 'all')),
  );
  frame.after(live);
  show(entry);
  return {
    update(result) {
      last = result;
      if (selected !== last.section) show(last.section);
      for (const m of Object.keys(last.locations)) {
        if (markers.has(m)) continue;
        const button = add(live, m, () => {
          if (last.locations[m]) onView(m);
        });
        button.dataset.ball = m;
        markers.set(m, button);
      }
      for (const [m, b] of markers) {
        const loc = last.locations[m];
        b.hidden = !loc;
        if (!loc) continue;
        b.textContent = m + (loc.near ? ' near ' : ' · ') + (shortNames[loc.id] ?? loc.id);
        b.title = 'Follow ' + m + ' near ' + loc.id;
      }
    },
    get selected() {
      return selected;
    },
    focus(leaf) {
      if (!leaf) return show(selected);
      caption.textContent =
        leaf.id + ' · ' + leaf.kind + ' · ' + (byName.get(scene.scope.index.get(leaf.id))?.name ?? '');
    },
    dispose() {
      bar.remove();
      caption.remove();
      live.remove();
    },
  };
}
