// The camera is a reader of the assembly. No operation here touches the solver.
export function cameraTools(orbit, {fit, manual, pick, draw}) {
  const canvas = orbit.domElement,
    camera = orbit.object;
  const bar = document.createElement('div');
  bar.className = 'camera-tools';
  bar.setAttribute('role', 'group');
  bar.setAttribute('aria-label', 'Camera');
  canvas.parentElement.before(bar);
  function button(text, name, action) {
    const b = document.createElement('button');
    b.type = 'button';
    b.textContent = text;
    b.title = name;
    b.setAttribute('aria-label', name);
    b.onclick = action;
    bar.append(b);
  }
  function zoom(factor) {
    manual();
    camera.zoom = Math.min(orbit.maxZoom, Math.max(orbit.minZoom, camera.zoom * factor));
    camera.updateProjectionMatrix();
    draw();
  }
  button('−', 'Zoom out', () => zoom(1 / 1.5));
  button('+', 'Zoom in', () => zoom(1.5));
  button('Fit', 'Fit', fit);
  orbit.addEventListener('start', manual);
  orbit.addEventListener('change', draw);

  // A pinch can end with a stationary finger on a leaf. Once a second
  // pointer or a drag has been seen, the gesture is no longer a tap.
  let start;
  function isTap(e) {
    return (
      start && e.pointerId === start.id && Math.hypot(e.clientX - start.x, e.clientY - start.y) <= 5
    );
  }
  canvas.addEventListener('pointerdown', (e) => {
    start = e.isPrimary && e.button === 0 ? {id: e.pointerId, x: e.clientX, y: e.clientY} : null;
  });
  canvas.addEventListener('pointermove', (e) => {
    if (!isTap(e)) start = null;
  });
  canvas.addEventListener('pointercancel', () => {
    start = null;
  });
  canvas.addEventListener('pointerup', (e) => {
    const tap = isTap(e);
    start = null;
    if (tap) pick(e);
  });
  return () => bar.remove();
}
