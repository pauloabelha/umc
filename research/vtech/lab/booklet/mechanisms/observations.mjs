export function notes(details) {
  const caption = (step) =>
    'B · normal, cyan. C · metal control, orange. ' +
    step +
    ' The gaps are free falls. Mounts and clearances are unmeasured.';
  return {
    semantic: caption('One step marks one component.'),
    physical: caption('One step advances 1/960 s.'),
    limits: 'receipts/README.md',
    appearance:
      'The shells follow the inventory illustrations. Choose Colliders to see contact surfaces or Cubes to see their lattice cells. Tap the same button again to restore the shells.',
    ...details,
  };
}

// Measure the observed completions. A retained arrival does not count as an exit.
export function reading({status, tick, history, waiting, active}, physical) {
  const row = history.at(-1);
  let drops = 0,
    pairs = 0;
  for (const event of history) {
    if (event.status !== 'pass') continue;
    drops++;
    if (event.balls?.length === 2) pairs++;
  }
  const output = row?.balls?.length === 2 ? 'Both' : (row?.material ?? row?.balls?.join(''));
  const description = {
    ready: 'Ready',
    waiting: waiting + ' held',
    running: physical ? 'In motion' : active,
    fail: 'Failed · ' + (row?.port ?? row?.cause ?? 'exit or readiness missing'),
    pass: output + ' → ' + (row?.port ?? row?.exit) + ' · ' + drops + ' complete',
  }[status];
  return {
    dataset: {result: status, tick, drops, pairs},
    text:
      description +
      ' · ' +
      (physical ? (tick / 960).toFixed(3) + ' s' : tick + (tick === 1 ? ' step' : ' steps')),
  };
}
