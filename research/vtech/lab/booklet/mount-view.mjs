// End elevation through the proposed mounting points. The dashed
// outline is reserved clearance. Render only the cubes in the manifest.
export function mountView(host, {size, name, mounts, color, note, evaluate}) {
  const [width, height] = size;
  const box = document.createElement('details');
  const summary = document.createElement('summary');
  summary.textContent = 'Try a support stack';
  const bar = document.createElement('div');
  bar.className = 'bar';
  const levels = document.createElement('select'),
    kind = document.createElement('select');
  levels.setAttribute('aria-label', 'Elevation');
  kind.setAttribute('aria-label', 'Support cube');
  for (let i = 0; i <= 8; i++)
    levels.append(new Option(i ? 'Raise by ' + i : 'On base', i, i === 2, i === 2));
  for (const id of mounts) kind.append(new Option(id, id));
  const diagram = document.createElement('div');
  diagram.className = 'support-plan';
  const result = document.createElement('output');
  const caption = document.createElement('p');
  caption.className = 'caption';
  caption.textContent = note;
  diagram.style.gridTemplateColumns = 'repeat(' + width + ', 24px)';
  bar.append(levels, kind, result);
  box.append(summary, bar, diagram, caption);
  host.append(box);
  function draw() {
    const y = Number(levels.value);
    const {layout, supports} = evaluate(y, kind.value);
    diagram.replaceChildren();
    diagram.style.gridTemplateRows = 'repeat(' + (height + y) + ', 24px)';
    const outline = document.createElement('span');
    outline.textContent = name;
    outline.style.gridArea = '1 / 1 / span ' + height + ' / span ' + width;
    diagram.append(outline);
    for (const {
      cell: [x, h],
      kind,
      id,
    } of supports) {
      const cube = document.createElement('i');
      cube.style.gridColumn = x + 1;
      cube.style.gridRow = height + y - h;
      cube.style.backgroundColor = color(kind);
      cube.title = kind + ' · ' + id;
      diagram.append(cube);
    }
    result.textContent =
      layout.cells.size + ' cubes · ' + layout.tree.bounds.size[1] + ' levels overall';
  }
  levels.onchange = kind.onchange = draw;
  draw();
}
