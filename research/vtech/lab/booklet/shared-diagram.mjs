// Both entrances share one storage cell. The Blind wire can be followed
// through the very same bits as the normal decrement.
export function drawShared({
  svg,
  label,
  quiet,
  inlet,
  exit,
  cell,
  outlet,
  connect,
  active,
  cursor,
  cross,
  count,
}) {
  const single = count === 1,
    names = ['Branch', 'Blind'];
  const ins = [131, 231],
    outs = [104, 158, 231];
  for (let site = 0; site < count; site++) {
    const y = (single ? 64 : 39) + 122 * site,
      bottom = y + 82;
    const box = cell(site, 79, y, 201, 82);
    for (const [k, x] of ins.entries()) {
      // At the single switch show the request that just completed.
      // Its return targets are named below the three outlets.
      const on = single && cross ? cross.entrance === (k ? 'L' : 'S') : cursor === 2 * site + k;
      inlet(x, y, 2 * site + k, on);
      box.append(label(x, y + 18, names[k], 14, quiet, on ? 750 : 550));
    }
    for (const [out, x] of outs.entries()) {
      const start = `M${x} ${bottom}`;
      outlet(box, site, out, x, bottom, ['0', '1', 'Blind'][out]);
      connect(site, out, (dest) => {
        if (single) {
          if (!names[dest]) return null;
          const tx = [74, 173, 277][out];
          exit(tx, 181, '→ ' + names[dest], active(site, out));
          return `${start} C${x} 166 ${tx} 159 ${tx} 181`;
        }
        if (dest === -2)
          return (
            start + (site ? ' Q104 262 65 262' : ' Q104 147 69 147 Q45 147 45 170 V242 Q45 262 65 262')
          );
        if (dest === -3) return start + ' L231 262';
        if (dest === 2) return start + ' C158 133 131 129 131 141';
        if (dest === 3) return start + ' L231 141';
        if (dest === 1)
          return start + ' V277 Q158 301 182 301 H293 Q317 301 317 277 V43 Q317 19 293 19 H231';
        return null;
      });
    }
  }
  if (!single) {
    const repair = label(338, 160, 'Repair', 14, quiet);
    repair.setAttribute('transform', 'rotate(-90 338 160)');
    svg.append(repair);
    exit(65, 262, 'Decremented', cursor === -2);
    exit(231, 262, 'Zero', cursor === -3);
  }
}
