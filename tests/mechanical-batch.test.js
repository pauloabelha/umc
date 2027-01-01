import assert from 'node:assert/strict';
import test from 'node:test';
import {createBatch} from '../src/mechanics/batch.js';

const model = new URL('./fixtures/batch-model.mjs', import.meta.url);
const gains = [-4, 10, -9];
for (const workers of [0, 2]) {
  test('Ordered batches, reuse and shutdown with ' + workers + ' workers', async t => {
    const count = new Int32Array(new SharedArrayBuffer(4));
    const pool = await createBatch(model, {workers, chunkSize: 2, config: {gains, count}});
    t.after(() => pool.close());
    const first = pool.map([{head: 4, wait: 20}, {head: 3}, {head: 8}, {head: 9}, {head: 6}]);
    const empty = pool.map([]);
    const second = pool.map([{head: 5}]);
    const closing = pool.close();
    assert.deepEqual(await first, [1, null, 5, 6, 3]);
    assert.deepEqual(await empty, []);
    assert.deepEqual(await second, [2]);
    await closing;
    assert.equal(count[0], workers || 1);
    await assert.rejects(pool.map([]), /closed/);
  });

  test('Failures handled with ' + workers + ' workers', async t => {
    await assert.rejects(createBatch(model, {workers, config: {invalid: true}}), /candidate evaluator/);
    const pool = await createBatch(model, {workers, chunkSize: 1, config: {gains}});
    t.after(() => pool.close());
    const bad = pool.map([{head: 4, wait: 10}, {}]);
    const good = pool.map([{head: 7}]);
    await assert.rejects(bad, /offset 1: .*Missing head/);
    assert.deepEqual(await good, [4]);
    if (workers) {
      await assert.rejects(pool.map([{head: 4, fn: () => 0}]), /offset 0/);
      assert.deepEqual(await pool.map([{head: 6}]), [3]);
    }
  });
}

test('An unexpected worker exit rejects outstanding work', async t => {
  const pool = await createBatch(model, {workers: 1, config: {gains}});
  t.after(() => pool.close());
  await assert.rejects(pool.map([{crash: true}]), /exited with code 7/);
});

test('Options fail before launch', async () => {
  await assert.rejects(createBatch(model, {chunkSize: 0}), /chunkSize/);
  await assert.rejects(createBatch(model, {workers: -1}), /workers/);
  await assert.rejects(createBatch('file:///model.mjs'), /local model URL/);
});
