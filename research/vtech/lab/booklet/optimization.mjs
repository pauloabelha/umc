import {planChapter} from './library/optimize.mjs';
import {git} from './references.mjs';

export function bindOptimizer(root, id) {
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
  panel.ontoggle = () => {
    if (!panel.open || box.childElementCount) return;
    const plan = planChapter(root, id);
    if (plan.protected) {
      add('p', plan.protected);
      return;
    }
    const {after, removed, added, before, planned} = plan;
    add(
      'strong',
      planned === null
        ? 'Transport components · ' + removed + ' → ' + added
        : 'Powered lifts · ' + before + ' → ' + planned,
    );
    add(
      'p',
      {
        'direct-loop':
          'Both arms feed the same wheel. It raises the marble three levels. A T-08 drops one on the way back. This is the candidate running above.',
        'simple-loop':
          'The lift inlet marks a completed lap. A three-level lift needs three levels of descent. The installed model uses a separate 60 mm rise and ramp.',
        'direct-counter':
          'One lift after B can feed the lift shared with A. This assumes two levels per stage and level joins. The simulator still runs the thirteen-wheel reference.',
      }[id] ??
        (after.kept.size && [...after.kept.values()].some((n) => n.kind === 'Shared bit')
          ? 'Only inter-room paths change. Shared rooms keep all their internal parts. Mounting heights remain open.'
          : 'Direct logical wires need no transport components. The installed tracks still guide the physical marble.'),
    );
    add(
      'p',
      'One travelling marble at a time. The same marble reaches the same next inlet or exit. Travel times can change.',
    );
    const sample = after.routes.slice(0, 5);
    for (const {from, to, path} of sample)
      add('div', [from, ...path.map((key) => after.pass.get(key).kind), to].join(' → '));
    if (after.routes.length > sample.length)
      add('small', 'Showing the first five of ' + after.routes.length + ' paths.');
    const a = add('a', 'Read the optimization rules ↗');
    a.href = git + 'research/vtech/lab/booklet/compact/README.md';
    a.target = '_blank';
    a.rel = 'noopener';
  };
}
