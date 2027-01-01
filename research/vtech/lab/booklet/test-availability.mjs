import assert from 'node:assert/strict';
import {explainPhysics, layersFor} from './availability.mjs';
import {catalog, lessonFor} from './booklet.mjs';
import {chapterFor} from './run-presentation.mjs';
import {newRun} from './model.mjs';
import {content, mechanismText} from './reader-content.mjs';
import {rfLessons,rfById} from './rf-reader.mjs';
import {boardCore} from './connected/contract.mjs';
import {decjzInventory} from './decjz-contract.mjs';
import {sharedRoomInventory} from './shared-room-contract.mjs';

assert.deepEqual(
  new Set(catalog.keys()),
  new Set([...Object.keys(content), ...Object.keys(mechanismText), ...rfLessons.map(s=>s.id)]),
);
let inputs = 0;
for (const [id, entry] of catalog) {
  const chapter = entry.standalone ? null : chapterFor(id);
  for (const input of chapter?.inputs ?? [null]) {
    const run = chapter && newRun(chapter, input);
    const page = lessonFor(entry, run, entry.option?.options[0][0]);
    const upper = !chapter || chapter.direct ? 'absent' : 'ready';
    const candidate =
      id==='rf-bit' || !rfById.has(id) && (!run || run.net.kind === 'ordinary-rockers' || ['shared', 'decjz'].includes(chapter.direct));
    assert.deepEqual(
      page.available,
      {
        source: upper,
        isa: upper,
        umc: run || rfById.has(id) ? 'ready' : 'absent',
        native: 'ready',
        physics: candidate ? 'candidate' : 'open',
      },
      id,
    );
    if (run) inputs++;
    // One inventory per topology. Other poses must leave the layer set intact.
    if (run && input !== chapter.inputs[0]) continue;
    const info = page.evidence();
    assert.equal(info, page.evidence());
    assert(info.note);
    if (!candidate) assert(info.reason);
    for (const {target} of info.parts) assert(catalog.has(target), target);
    const counts = Object.fromEntries(info.parts.map(({target, count}) => [target, count]));
    if (id === 'direct-shared') {
      assert.equal(info.connections, sharedRoomInventory.connections);
      assert.deepEqual(counts, {
        'direct-bit': sharedRoomInventory.rockers,
        barrel: sharedRoomInventory.barrels,
        magnetic: sharedRoomInventory.sorters,
        merge: sharedRoomInventory.merges - 2,
      });
      assert.match(info.note, /2 custom Y guides/);
      const report = await page.optimization();
      assert.equal(report.title, '8 powered wheels · 2 returns');
      assert.deepEqual(
        report.routes.map((s) => s.split(' → ').slice(1)),
        [
          ['3 wheels', 'merge3.right'],
          ['5 wheels', 'merge2.right'],
        ],
      );
      for (const layout of ['compact', 'reference']) {
        const prior = lessonFor(entry, run, layout).evidence();
        assert.equal(prior.parts.find((p) => p.target === 'merge').count, sharedRoomInventory.merges);
      }
    } else if (id === 'direct-decjz') {
      // The second copy must not be expanded to inspect identical wiring.
      const installed = await page.inspection.resolve();
      assert.deepEqual(explainPhysics(installed, true).parts, info.parts);
      const lifts = (node) =>
        node.kind === 'FerryElevator' ? 1 : node.children.reduce((n, child) => n + lifts(child), 0);
      const report = await page.optimization();
      assert.equal(report.title, lifts(installed) + ' powered wheels');
      assert.equal(
        report.routes.length,
        installed.children.filter((n) => n.kind === 'Connecting track').length,
      );
      const core = boardCore(input[0]);
      const [first, second, join] = core.children;
      const repeated = new Proxy(second, {
        get(node, key) {
          assert(!['children', 'wires'].includes(key));
          return node[key];
        },
      });
      assert.deepEqual(explainPhysics({...core, children: [first, repeated, join]}, true), info);
      assert.equal(info.roomRoutes, decjzInventory.internalRoomRoutes);
      assert.equal(info.boardWires, decjzInventory.boardConnections);
      assert.equal(info.connections, 8); // Six room outlets, the input and the explicit join.
      assert.deepEqual(counts, {
        'direct-shared': decjzInventory.rooms,
        'direct-bit': decjzInventory.rockers,
        barrel: decjzInventory.barrels,
        magnetic: decjzInventory.sorters,
        merge: decjzInventory.merges - 2 * decjzInventory.rooms,
      });
    } else if (!candidate && run) {
      assert.equal(info.rooms, run.n.initial.length);
      assert.equal(counts['direct-shared'], info.rooms);
      assert.equal(
        counts.merge,
        info.rooms * sharedRoomInventory.merges +
          page.component.children.filter((c) => c.lessonId === 'merge').length,
      );
    }
  }
}

// Metadata and a familiar name never create an executable adapter.
assert.equal(layersFor({physics: {badge: 'M-08'}}).physics, 'open');
assert.equal(layersFor({physics: {mount() {}}}).physics, 'candidate');
const unusual = {
  id: 'custom',
  lessonId: 'custom',
  kind: 'Custom',
  limits: 'Joint fit unknown.',
  wires: [],
  children: [
    {lessonId: 'diverter', kind: 'Diverter', children: []},
    {children: [{lessonId: 'diverter', kind: 'Diverter', children: []}]},
  ],
};
assert.deepEqual(explainPhysics(unusual, false).parts, [
  {target: 'diverter', label: '2 × Diverter', count: 2},
]);
console.log(`PASS layer availability across ${catalog.size} lessons and ${inputs} circuit inputs`);
