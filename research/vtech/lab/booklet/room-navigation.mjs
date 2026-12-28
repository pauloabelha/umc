// Read-only cameras. A cutaway hides other subassemblies, never their
// contacts. Tapping a marble selects its actual position in the same world.
export function roomNavigation(frame, scene, onView) {
  const bar = document.createElement('nav'),
    caption = document.createElement('p');
  bar.className = 'room-lens';
  bar.setAttribute('aria-label', 'Shared bit cutaway');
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
  const {byName} = scene.scope;
  const select = document.createElement('select');
  select.setAttribute('aria-label', 'Powered return');
  select.append(new Option('Returns', ''));
  const live = document.createElement('div');
  live.className = 'room-live';
  const markers = {};
  const shortName = (id) =>
    ({
      'B/tray': 'tray',
      'B/receiver': 'barrel outlet',
      D: 'shared bit',
      C: 'control lever',
      H: 'helper lever',
    })[id] ?? id;
  let last,
    selected = 'memory';
  function show(key) {
    const info = byName.get(key);
    for (const [id, button] of buttons) button.setAttribute('aria-pressed', String(key === id));
    select.value = info?.material ? key : '';
    select.dataset.current = String(!!select.value);
    caption.textContent =
      key === 'core'
        ? 'The lower rocker stores the bit. Two upper rockers count meetings in the barrel. Choose All tracks to see the returns.'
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
  select.onchange = () => go(select.value || 'memory');
  bar.append(select);
  buttons.set(
    'all',
    add(bar, 'All tracks', () => go(selected === 'all' ? 'memory' : 'all')),
  );
  frame.after(live);
  for (const m of ['B', 'C']) {
    const b = add(live, m, () => {
      if (!last?.locations[m]) return;
      onView(m);
    });
    b.hidden = true;
    b.dataset.ball = m;
    markers[m] = b;
  }
  show('memory');
  return {
    update(result) {
      last = result;
      if (selected !== last.section) show(last.section);
      for (const [m, b] of Object.entries(markers)) {
        const loc = last.locations[m];
        b.hidden = !loc;
        if (!loc) continue;
        b.textContent = m + (loc.near ? ' near ' : ' · ') + shortName(loc.id);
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
    choose: go,
    dispose() {
      bar.remove();
      caption.remove();
      live.remove();
    },
  };
}
