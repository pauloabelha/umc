export function bindOptimizer(inspect) {
  const panel = document.getElementById('optimizer'),
    box = panel.querySelector('div');
  panel.open = false;
  box.replaceChildren();
  function add(tag, value) {
    const el = document.createElement(tag);
    el.textContent = value;
    box.append(el);
    return el;
  }
  panel.ontoggle = async () => {
    if (!panel.open || box.childElementCount) return;
    const pending = add('span', 'Reading wiring…');
    let report;
    try {
      report = await inspect();
    } catch {
      if (pending.isConnected) pending.textContent = 'The wiring could not be loaded.';
      return;
    }
    if (!pending.isConnected) return;
    pending.remove();
    const {title, notes, routes = [], href} = report;
    if (title) add('strong', title);
    for (const text of notes) add('p', text);
    for (const route of routes.slice(0, 5)) add('div', route);
    if (routes.length > 5) add('small', 'Showing the first five of ' + routes.length + ' paths.');
    if (!href) return;
    const a = add('a', 'Read the optimization rules ↗');
    a.href = href;
    a.target = '_blank';
    a.rel = 'noopener';
  };
}
