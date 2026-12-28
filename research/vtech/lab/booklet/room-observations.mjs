// Presentation of a worker snapshot only. These labels have no say in
// admission, readiness, routing or the exit observed by the installation.
export function installationNote(parts, semantic, layout) {
  const lifts = parts.returnExp.parts.filter((p) => p.kind === 'FerryElevator').length;
  const note = semantic
    ? 'Each marker identifies the contacted part. B must return before the next request.'
    : layout === 'shared'
      ? 'Two custom Y guides share the lifts. From 0, try Branch twice and Blind twice. On the second Blind, B takes the control outlet at X.'
      : layout === 'compact'
        ? 'Three-level lifts and custom adapters. From 0, Branch then Blind loses B at the barrel.'
        : 'Experimental 40 mm extension at merge3. Repeated Blind can fail. Wait for B to return.';
  return lifts + ' powered wheels · ' + note;
}

export function roomReading({view, status, latest, tick, events, completed}, semantic) {
  const crossing = events.find((e) => e.port === 'D.left' || e.port === 'D.right');
  const time = semantic ? tick : tick / 960;
  const misroute = events.find((e) => e.port === 'X.control' && e.material === 'B');
  const label = {
    ready: 'Awaiting preparation',
    waiting: 'B held · ready',
    pass: 'Exit ' + latest?.exit + ' · B held',
    running: events.at(-1)?.port ?? 'In motion',
    fail: misroute
      ? 'Failed · B took the control outlet at X'
      : latest?.cause === 'escaped' && latest.balls.some((b) => b.terminal === 'C.exit') && !latest.held
        ? 'Failed · C exited but B escaped'
        : 'Failed · ' + latest?.cause + (events.length ? ' after ' + events.at(-1).port : ''),
  }[status];
  return {
    dataset: {
      crossing: crossing?.material ?? '',
      result: status,
      drops: completed,
      word: view.word,
      time,
      out: status === 'pass' ? latest.exit : '',
    },
    text: [
      crossing && crossing.material + ' crossed D',
      'D = ' + view.word,
      label,
      semantic ? tick + (tick === 1 ? ' round' : ' rounds') : time.toFixed(2) + ' s',
    ]
      .filter(Boolean)
      .join(' · '),
    log: events.map((e) => e.tick + '  ' + e.material + '  ' + e.port).join('\n'),
  };
}
