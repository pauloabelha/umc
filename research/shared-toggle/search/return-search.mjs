// Preregistered scope: deterministic wires, one M passage, correct caller,
// both initial bits, one caller bit, no geometric inference.
function experiment(n, mode) {
  const ins = ['M', 'C', 'F', 'G'].slice(0, n + 1);
  const out = ['A', 'B', 'M0', 'M1', ...(n ? ['C0', 'C1'] : []), ...ins.slice(2)];
  const targets = [...ins, 'a', 'b'];
  const wire = {};
  function run(src, r, c, trace) {
    let visits = 0, p = wire[src];
    const seen = new Set();
    while (ins.includes(p)) {
      const key = p + r + c + visits;
      if (seen.has(key)) return null;
      seen.add(key);
      const prev = p;
      if (p === 'M') {
        if (++visits > 1) return null;
        p = wire['M' + r];
        r ^= 1;
      } else if (p === 'C') {
        p = wire['C' + c];
        c ^= 1;
      } else {
        p = wire[p];
        c ^= 1;
      }
      trace?.push([prev, p, r, c]);
    }
    return p === src.toLowerCase() && visits === 1 ? [r, c] : null;
  }
  function accepts() {
    const todo = [[0, 0], [1, 0]], done = new Set();
    while (todo.length) {
      const [r, c] = todo.pop(), key = r + 2 * c;
      if (done.has(key)) continue;
      done.add(key);
      for (const a of ['A', 'B']) {
        const next = run(a, r, c);
        if (!next || (mode === 'clean' && next[1] !== 0)) return false;
        if (mode === 'reachable') todo.push(next);
      }
    }
    return true;
  }
  let total = 0, count = 0, example, traces;
  function gen(i) {
    if (i === out.length) {
      total++;
      if (!accepts()) return;
      count++;
      if (!example) {
        example = { ...wire };
        traces = [];
        for (const a of ['A', 'B']) for (const r of [0, 1]) {
          const t = [];
          run(a, r, 0, t);
          traces.push([a, r, t]);
        }
      }
      return;
    }
    for (const to of targets) {
      wire[out[i]] = to;
      gen(i + 1);
    }
  }
  gen(0);
  return { mode, n, total, count, example, traces };
}
for (const mode of ['clean', 'fresh', 'reachable']) {
  for (const n of [0, 1, 2, 3]) console.log(JSON.stringify(experiment(n, mode)));
}
