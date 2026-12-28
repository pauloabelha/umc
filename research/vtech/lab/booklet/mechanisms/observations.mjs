const details = {
  merge: {
    scope:
      'Two proposed T-08 approaches feed the M-03 bowl. A downward crossing ends this test. The downstream T-10 spiral still jams in broader tests.',
    proof: 'The room model treats a merge as a wire joining a common destination.',
  },
  barrel: {
    scope:
      'A hinged M-18 tray releases the marbles onto a candidate T-08 receiver. First retention is checked at 1.5 s and rearm 3 s after the second drop. Wider tests found escapes and failed releases.',
    proof:
      'The room model releases two different marbles together. The tray may discharge them at different times.',
  },
  magnetic: {
    limits: 'barrel-sorter-lateral-envelope.md',
    semantic: 'The M-56 is the magnetic rail. B drops into the T-17 bend. C reaches the blue receiver.',
    physical:
      'Paths show the last measured flight of each marble. B is cyan, C is orange. Mounts are unmeasured.',
    scope:
      'The amber rail follows the VTech illustrations. The T-17 bend and extended blue receiver are estimates. The isolated test starts the ball just beneath the rail. Shared bit tests the approach from the barrel.',
    proof: 'The room model assumes separation by material. It does not establish magnetic capture.',
  },
};

export function notes(name) {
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
    ...details[name],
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
