// The builder supplies executable layers. A caption or a diagram alone
// cannot qualify a component for a physics run.
export function layersFor(layers) {
  const status = (layer) => (layer ? 'ready' : 'absent');
  return {
    source: status(layers.source),
    isa: status(layers.isa),
    umc: status(layers.umc),
    native: status(layers.native),
    physics: typeof layers.physics?.mount === 'function' ? 'candidate' : 'open',
  };
}

// These captions describe experiments, never their availability or wiring.
// The reusable room has one static topology across all initial bit values.
const experiments = new Map(
  Object.entries({
    'direct-bit': {
      label: 'M-08 rocker',
      note: 'Gravity turns the M-08 rocker. Its hinge, rails and stops are estimates.',
    },
    'simple-loop': {
      note: 'One wheel lifts the marble 60 mm. Wheel and ramp joints still need measurements.',
    },
    'direct-loop': {
      note: 'One wheel serves both exits. Its rotor, Y junction, rim and supports need measurements.',
    },
    'direct-counter': {
      note: 'The 13-wheel model runs. Clearance checks found intersecting surfaces.',
    },
    'direct-inc': {
      note: 'Two M-08 rockers pass the carry. The high-bit capture neck is unmeasured.',
    },
    'direct-dec': {
      note: 'Two M-08 rockers pass the borrow. The high-bit capture neck is unmeasured.',
    },
    'direct-problem': {
      note: 'This experiment runs ordinary DEC. After underflow, a second drop leaves 10.',
    },
    merge: {
      label: 'merge',
      unit: true,
      note: 'Two ramps feed one bowl. The downstream spiral misses some arrivals.',
    },
    barrel: {
      label: 'M-18 barrel',
      unit: true,
      note: 'The tray tips under a pair of marbles. It can fail to return to its ready position.',
    },
    magnetic: {
      label: 'M-56 sorter',
      unit: true,
      note: 'The M-56 model separates B and C. The magnetic field and entry speed need measurements.',
    },
    'rf-bit': {
      note: 'Connected RF-bit candidate. Actual gravity, drives and contacts; custom Merge and connecting tracks. Stock construction remains unverified.',
    },
    'direct-decjz': {
      note: 'Both helpers must return before the next request. One shaft timing test sent C through a helper lane. The model rejected the run even though the exit read Zero.',
    },
    'direct-shared': {
      label: 'shared bit',
      room: true,
      note: 'B waits in the barrel. Each request sends C.',
    },
  }),
);

// Count reusable subassemblies, including explicit joins on the parent board.
// Expand one room per parent. All its instances use the same template, while
// their retained poses and helper locations belong to individual sessions.
export function explainPhysics(component, candidate) {
  const links = new Map();
  let rooms = 0,
    roomRoutes = 0,
    boardWires = 0;
  function visit(parent, copies) {
    let template,
      instances = 0;
    for (const child of parent.children) {
      const target = child.lessonId,
        spec = experiments.get(target);
      if (target && target !== component.lessonId) {
        if (!links.has(target)) links.set(target, {target, count: 0, label: spec?.label ?? child.kind});
        links.get(target).count += copies;
      }
      if (spec?.room) {
        template ??= child;
        instances += copies;
      } else if (!spec?.unit) visit(child, copies);
    }
    if (template) {
      rooms += instances;
      roomRoutes += instances * template.wires.length;
      boardWires += instances * template.outputs.length;
      visit(template, instances);
    }
  }
  visit(component, 1);
  const connections = component.wires.length;
  const parts = Array.from(links.values(), ({target, count, label}) => ({
    target,
    count,
    label: count + ' × ' + label,
  }));
  const spec = experiments.get(component.lessonId);
  let note, reason;
  if (candidate) {
    note = spec?.note ?? (component.limits || 'Stock geometry remains unverified.');
    if (spec?.room) {
      const guides = component.children.filter((child) => child.kind === 'Passive Y').length;
      note += guides
        ? ' This layout uses ' + guides + ' custom Y guides and ' + connections + ' core connections.'
        : ' Longer sequences can lose B. ' + connections + ' actual semantic connections.';
    }
  } else {
    reason =
      rooms > 1
        ? `The ${rooms.toLocaleString('en-US')} shared bits need connected return tracks and verified handoffs.`
        : rooms
          ? 'The shared bit needs a verified connection to its return tracks.'
          : component.limits || 'The physical connections need verification.';
    note = 'No connected physics assembly yet. ';
    note += rooms
      ? `${rooms} shared ${rooms === 1 ? 'bit' : 'bits'} · ${roomRoutes} internal routes · ${boardWires} board wires from Shared Bit outlets.`
      : component.limits;
  }
  return {note, reason, parts, connections, rooms, roomRoutes, boardWires};
}
