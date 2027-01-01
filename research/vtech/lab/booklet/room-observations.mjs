// Presentation of a worker snapshot only. These labels have no say in
// admission, readiness, routing or the exit observed by the installation.
export function installationNote(parts, semantic, layout) {
  const lifts = parts.returnExp.parts.filter((p) => p.kind === 'FerryElevator').length;
  if (parts.slots) {
    const note = semantic
      ? 'Markers show leaf contacts.'
      : layout==='rf-connected' ? 'Connected candidate: custom Merge and return adapters; stock fit remains open.' : 'Track joins and lift clearances are experimental.';
    return lifts + ' powered wheels · ' + note + ' Prepare loads a B in each room. Run releases one C.';
  }
  const note = semantic
    ? 'Each marker identifies the contacted part. B must return before the next request.'
    : layout === 'shared'
      ? 'Two custom Y guides share the lifts. Try Branch twice and Blind twice. A taller rim at X and a rebalanced barrel are experimental.'
      : layout === 'compact'
        ? 'Three-level lifts and custom adapters. From 0, Branch then Blind loses B at the barrel.'
        : 'Experimental 40 mm extension at merge3. Repeated Blind can fail. Wait for B to return.';
  return lifts + ' powered wheels · ' + note;
}

export function roomReading({view, phase, status, latest, tick, events, completed}, semantic) {
  const crossing = events.find((e) => /(?:^|\/)D\.(left|right)$/.test(e.port));
  const board = view.width > 1;
  const held = board ? 'Helpers held' : 'B held';
  const time = semantic ? tick : tick / 960;
  const misroute = events.find((e) => /(?:^|\/)X\.control$/.test(e.port) && e.material === 'B');
  const label = {
    ready: 'Awaiting preparation',
    waiting: held + ' · ready',
    pass: 'Exit ' + latest?.exit + ' · ' + held,
    running: events.at(-1)?.port ?? 'In motion',
    fail: misroute
      ? 'Failed · B took the control outlet at ' + misroute.port.split('.')[0]
      : latest?.cause === 'escaped' && latest.balls?.some((b) => b.terminal === 'C.exit') && !latest.held
        ? 'Failed · C exited but B escaped'
        : 'Failed · ' + latest?.cause + (events.length ? ' after ' + events.at(-1).port : ''),
  }[status];
  const row = latest?.status === status ? latest : null;
  const log = events.map((e) => e.tick + '  ' + e.material + (board ? ' ' + e.id : '') + '  ' + e.port);
  if (board && row) {
    if (row.exit) log.push(row.exitTick + '  exit  ' + row.exit);
    log.push(tick + '  helpers held ' + row.held + ' · settled ' + row.settled);
    if (row.errors) log.push(...row.errors);
  }
  return {
    dataset: {
      crossing: crossing?.material ?? '',
      result: status,
      drops: completed,
      ready: phase === 'ready',
      observedExit: row?.exit ?? '',
      word: view.word,
      ...(view.xy!==undefined?{poses:view.xy,digit:view.digit}:{}),
      time,
      out: status === 'pass' ? latest.exit : '',
    },
    text: [
      !board && crossing && crossing.material + ' crossed D',
      view.xy!==undefined ? 'XY = '+view.xy+' · digit '+view.digit : board ? view.word.toString(2).padStart(view.width, '0') : 'D = ' + view.word,
      label,
      semantic ? tick + (tick === 1 ? ' round' : ' rounds') : time.toFixed(2) + ' s',
    ]
      .filter(Boolean)
      .join(' · '),
    log: log.join('\n'),
  };
}
