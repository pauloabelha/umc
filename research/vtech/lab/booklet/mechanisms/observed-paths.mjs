// Project a short, unmodified record of ball centers into the current camera.
// No predicted path, reused motion or connection back to the simulator.
import {Vector3} from 'three';

export function observedPaths(stage) {
  const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  svg.classList.add('observed-paths');
  svg.setAttribute('aria-hidden', 'true');
  stage.append(svg);
  const samples = new Map();
  let visible = false;
  return {
    sample({material, position}, start = false) {
      if (start || !samples.has(material)) {
        samples.get(material)?.line.remove();
        const line = document.createElementNS(svg.namespaceURI, 'polyline');
        line.dataset.material = material;
        svg.append(line);
        samples.set(material, {points: [], line});
      }
      samples.get(material).points.push(new Vector3(...position));
    },
    show(on) {
      visible = on;
      svg.style.display = on ? 'block' : 'none';
    },
    project(camera, width, height) {
      if (!visible) return;
      const point = new Vector3();
      for (const {points, line} of samples.values()) {
        line.setAttribute(
          'points',
          points
            .map((p) => {
              point.copy(p).project(camera);
              return [((1 + point.x) * width) / 2, ((1 - point.y) * height) / 2]
                .map((n) => n.toFixed(2))
                .join(',');
            })
            .join(' '),
        );
      }
    },
  };
}
