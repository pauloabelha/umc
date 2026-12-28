// Each scene supplies camera actions. A view change never steps or resets the simulator.
export function viewToolbar(host, {flat, appearance, follow, fit, inside = false, cubes = true}) {
  host.className = 'viewbar part-bar';
  host.setAttribute('role', 'group');
  host.setAttribute('aria-label', 'View controls');
  const press = (button, on) => button.setAttribute('aria-pressed', String(on));
  function button(id, label, onclick) {
    const b = document.createElement('button');
    b.type = 'button';
    b.dataset.view = id;
    b.textContent = label;
    b.onclick = onclick;
    press(b, false);
    host.append(b);
    return b;
  }

  const orbit = button('orbit', '3D', () => project(false));
  const top = button('top', '2D', () => project(true));
  function project(isFlat) {
    setFollow(false);
    press(orbit, !isFlat);
    press(top, isFlat);
    flat(isFlat);
  }

  let mode = 'parts',
    following = false;
  const surfaces = new Map();
  function surface(id, label) {
    surfaces.set(
      id,
      button(id, label, () => display(mode === id ? 'parts' : id)),
    );
  }
  function display(next) {
    mode = next;
    for (const [id, b] of surfaces) press(b, id === mode);
    appearance(mode);
  }
  surface('colliders', 'Colliders');
  if (cubes) surface('cubes', 'Cubes');
  const track = button('follow', 'Follow', () => (following ? overview() : setFollow(true)));
  if (inside) surface('inside', 'Inside');

  function setFollow(on, target) {
    if (!following && !on) return;
    following = on;
    press(track, on);
    follow(on, target);
  }
  function overview() {
    setFollow(false);
    fit();
  }

  return {
    toggle(id, label, on, change) {
      const b = button(id, label, () => {
        on = !on;
        press(b, on);
        change(on);
      });
      press(b, on);
      return b;
    },
    reset() {
      display('parts');
      project(false);
    },
    enable(ready, canFollow = true) {
      for (const b of host.children) b.disabled = !ready || (b === track && !canFollow);
    },
    get following() {
      return following;
    },
    follow: setFollow,
    fit: overview,
  };
}
