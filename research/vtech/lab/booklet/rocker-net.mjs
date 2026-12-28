// Ordinary entry only: one retained physical-pose bit per seesaw.
// Conditional discrete contract, not stock geometry or rigid-body physics.
// Corresponds to UMCFormal.Lever.switch and UMCFormal.Lever.graph_step
// in research/shared-toggle/lean/Lever.lean. No shared-switch room is needed.
// A semantic visit changes the pose once and leaves on that same side.
// The shared room reuses this contract for D and both phase levers.
export function flipPose(pose) {
  if (pose !== 0 && pose !== 1) throw Error('Invalid rocker pose');
  return 1 - pose;
}

export function compileRockerNet({wire, initial, entry, terminalCount = 3}) {
  if (!initial.length || wire.length !== 3 * initial.length || !initial.every((x) => x === 0 || x === 1))
    throw Error('Invalid rocker input');
  const legal = (d) =>
    Number.isInteger(d) &&
    (d >= 0 ? d < 2 * initial.length && d % 2 === 0 : d <= -2 && d >= -1 - terminalCount);
  if (entry < 0 || !legal(entry)) throw Error('Rocker entry must be ordinary');
  const parts = Array.from(initial, (_, i) => {
    const exits = [wire[3 * i], wire[3 * i + 1]];
    if (!exits.every(legal)) throw Error('Ordinary rocker cannot route to a Blind inlet');
    return Object.freeze({id: i, kind: 'seesaw', inputs: 1, outputs: 2, exits: Object.freeze(exits)});
  });
  return Object.freeze({
    parts: Object.freeze(parts),
    initialPose: Uint8Array.from(initial, (b) => 1 - b),
    entry,
  });
}
export class RockerNet {
  constructor(topology, assembly = null) {
    this.assembly = assembly;
    this.topology = topology;
    this.kind = 'ordinary-rockers';
    this.poses = topology.initialPose.slice();
    this.stages = new Uint8Array(this.poses.length);
    this.cursor = topology.entry;
    this.calls = 0;
    this.contacts = 0;
    this.baseCost = 0;
    this.debt = 0;
  }
  // A new external marble is admitted only after a completed terminal exit.
  // Neither retained poses nor cumulative contacts are reset.
  admit() {
    if (this.cursor >= 0) throw Error('Previous marble still in circuit');
    this.cursor = this.topology.entry;
  }
  get bits() {
    return Uint8Array.from(this.poses, (pose) => 1 - pose);
  }
  balance() {
    if (this.contacts !== this.calls || this.baseCost !== this.calls || this.debt !== 0)
      throw Error('Rocker accounting mismatch');
  }
  step(record) {
    if (this.cursor < 0) return null;
    const site = this.cursor / 2,
      part = this.topology.parts[site];
    if (!part) throw Error('Illegal rocker inlet');
    const oldPose = this.poses[site];
    const path = [];
    let newPose, next;
    if (this.assembly) {
      const c = this.assembly.circuit;
      const marble = {id: 'B'};
      const rocker = site === 0 ? 'A' : 'B';
      if (!this.calls && this.assembly.entry && c.instances.some((i) => i.id === 'funnel')) {
        const entry = c.pass('funnel', marble, 'drop');
        if (c.next('funnel', entry.output)?.component !== rocker) throw Error('Disconnected inlet');
        path.push('funnel.' + entry.output);
      }
      const result = c.pass(rocker, marble, 'in', oldPose);
      newPose = result.state;
      path.push(rocker + '.' + result.output);
      let to = c.next(rocker, result.output);
      if (!to) {
        const terminal = part.exits[Number(result.output === 'right')];
        if (terminal >= 0) throw Error('Disconnected rocker outlet');
        next = terminal;
      } else {
        // Expand the passive transport and powered lifts until the next
        // hinge. A missing return cannot silently become a public exit.
        for (let i = 0; i < c.instances.length; i++) {
          if (to.component === 'A' || to.component === 'B') {
            next = to.component === 'A' ? 0 : 2;
            break;
          }
          const step = c.pass(to.component, marble, to.port);
          path.push(to.component + '.' + step.output);
          to = c.next(to.component, step.output);
          if (!to) throw Error('Broken transport at ' + path.at(-1));
        }
        if (next === undefined) throw Error('Transport cycle without a rocker');
      }
    } else {
      // Isolated reference for the aggregate UMC-to-rocker audit.
      newPose = flipPose(oldPose);
      next = part.exits[newPose];
    }
    this.poses[site] = newPose;
    this.cursor = next;
    this.calls++;
    this.contacts++;
    this.baseCost++;
    this.balance();
    const event = {
      kind: 'rocker',
      site,
      part: 'Seesaw',
      who: 'normal',
      marble: 'B',
      path,
      oldPose,
      newPose,
      bit: 1 - newPose,
      out: newPose,
      next,
      idle: false,
    };
    record?.(event);
    return {site, entrance: 'S', old: 1 - oldPose, out: newPose, next, bit: 1 - newPose};
  }
}
