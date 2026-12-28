// Source-level dependency check, not new Lean proof or physical execution.
// Enumerate distinct enabled interleavings from each fully ready bit/entry,
// including the helper's real post-exit contacts until the barrel is ready.
import assert from 'node:assert/strict';
import {roomStart, roomTick, roomCollect} from '../../papers/umc-course/engine/one-barrel-net.mjs';
import {
  elaborateRoom,
  nativeEventPath,
  roomEdges,
} from '../../papers/umc-course/engine/room-topology.mjs';
import {sharedRoomInventory} from './shared-room-contract.mjs';
const layout = elaborateRoom();
assert.equal(sharedRoomInventory.stockFit, false);
assert.equal(sharedRoomInventory.rockers, 3);
assert.equal(sharedRoomInventory.barrels, 1);
assert.equal(sharedRoomInventory.sorters, 3);
assert.equal(sharedRoomInventory.merges, 5);
const physicalRole = (id) => layout.pieces.find((p) => p.id === id.split('.')[0])?.role;
const allEdges = new Set(),
  reports = [];
for (const line of [0, 1])
  for (const bit of [0, 1]) {
    const complete = [],
      histories = new Set();
    function visit(state, trace, edges, firstExit = null) {
      assert.ok(trace.length <= 14, 'Unexpected progress bound');
      const ready = roomCollect(state);
      if (ready && firstExit === null) firstExit = {...ready, contacts: trace.length};
      if (ready && ready.stage === 0) {
        assert.equal(ready.channel, line ? 2 : bit);
        assert.equal(ready.bit, 1 - bit);
        assert.equal(state.helper, 'barrel');
        assert.equal(state.cPhase, 0);
        assert.equal(state.hPhase, 0);
        assert.equal(trace.length, line ? 12 : 2);
        assert.equal(trace.filter((e) => e.part.startsWith('D ·')).length, 1);
        const k = trace.map((e) => e.who + ':' + e.part).join('|');
        if (histories.has(k)) return;
        histories.add(k);
        complete.push({trace, edges, firstExit});
        return;
      }
      const next = new Map();
      for (const choice of [false, true]) {
        const e = roomTick(state, choice);
        if (!e) continue;
        next.set(JSON.stringify(e.room), e);
      }
      assert.ok(next.size > 0, 'Deadlock before ready');
      for (const e of next.values()) {
        const ids = nativeEventPath(layout, {...e, before: state});
        visit(e.room, [...trace, {who: e.who, part: e.part}], [...edges, ...ids], firstExit);
      }
    }
    visit(roomStart(line, bit, 0), [], layout.chains.get(line ? 'L.out' : 'S.out'));
    assert.ok(complete.length > 0);
    const edgeSets = complete.map((a) => new Set(a.edges));
    const used = [...new Set(complete.flatMap((a) => a.edges))].sort((a, b) => a - b);
    for (const e of used) allEdges.add(e);
    const mandatory = used.filter((e) => edgeSets.every((s) => s.has(e)));
    const paths = used.map((i) => {
      const r = layout.routes[i];
      return {
        id: i,
        from: r.from,
        to: r.to,
        fromRole: physicalRole(r.from),
        toRole: physicalRole(r.to),
        mandatory: mandatory.includes(i),
      };
    });
    reports.push({
      line: line ? 'Blind' : 'Branch',
      compilerBit: bit,
      pose: 1 - bit,
      distinctHistories: complete.length,
      firstExitStages: [...new Set(complete.map((x) => x.firstExit.stage))].sort(),
      contactsToReady: [...new Set(complete.map((x) => x.trace.length))],
      mandatoryRoutes: mandatory.length,
      usedRoutes: used.length,
      paths,
      example: complete[0],
    });
  }
assert.equal(sharedRoomInventory.connections, layout.routes.length);
assert.equal(allEdges.size, layout.routes.length);
console.log(
  JSON.stringify(
    {
      inventory: sharedRoomInventory,
      reports,
      coveredRoutes: allEdges.size,
      logicalEdges: roomEdges.length,
      scope:
        'Conditional semantic routes only. Physical components, measured port inclusion and stock transport remain unqualified.',
    },
    null,
    2,
  ),
);
