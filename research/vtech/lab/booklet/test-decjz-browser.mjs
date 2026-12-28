import {moreAction} from './browser-tools.mjs';
import {chromium} from 'playwright';
import assert from 'node:assert/strict';
const b = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const p = await b.newPage({viewport: {width, height: 900}}),
      errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(
      (process.env.UMC_URL ?? 'http://127.0.0.1:5210') +
        '/research/vtech/lab/booklet/index.html?lesson=direct-decjz',
    );
    await p.locator('[data-layer=physics]').click();
    const scope = p.locator('#physical-scope');
    assert.equal(await p.locator('[data-surface]:visible').count(), 1);
    assert.equal(await scope.locator('canvas').count(), 0);
    assert.deepEqual(
      await scope.locator('.cf-port').evaluateAll((ports) => ports.map((p) => p.dataset.port)),
      ['in', 'decremented', 'zero'],
    );
    await scope.getByText('Assembly details').click();
    assert.match(await scope.innerText(), /No connected physics assembly yet/);
    for (const label of ['6 × M-08 rocker', '2 × M-18 barrel', '6 × M-56 sorter', '11 × merge'])
      assert(await scope.getByRole('button', {name: label, exact: true}).isVisible());
    assert.match(await scope.innerText(), /40 room routes · 6 board wires/);
    await scope.getByRole('button', {name: 'Inspect fixed wiring'}).click();
    await p.locator('[data-layer=umc]').click();
    // Start at 3, then repeatedly admit new marbles without changing the input.
    await p.locator('[data-input-bit="0:0"]').click();
    await p.locator('[data-input-bit="0:1"]').click();
    for (let step = 0; step < 5; step++) {
      if (step > 0) await p.locator('#cross').click();
      if (!(await p.evaluate(() => window.__booklet.run.done))) {
        await moreAction(p, '#finish');
        await p.waitForFunction(() => window.__booklet.run.done);
      }
      const s = await p.evaluate(() => ({
        state: window.__booklet.run.observed.data,
        exit: window.__booklet.run.net.cursor,
        calls: window.__booklet.run.net.calls,
        debt: window.__booklet.run.net.debt,
        laps: window.__booklet.run.laps,
      }));
      assert.equal(s.state, Math.max(0, 2 - step));
      assert.equal(s.exit, step > 2 ? -3 : -2);
      assert.equal(s.laps, step + 1);
      assert.equal(s.calls, [1, 3, 4, 8, 12][step]);
    }
    assert.match(await p.locator('#status').innerText(), /ZERO/);
    await p.locator('[data-layer=physics]').click();
    await scope.getByRole('button', {name: 'Shared bit physics →'}).click();
    await scope.locator('canvas[data-section=all]').waitFor();
    assert.equal(await p.inputValue('#chapter-picker'), 'direct-shared');
    assert.equal(await p.locator('body').getAttribute('data-execution-layer'), 'physics');
    assert.equal(await p.locator('[data-surface]:visible').count(), 1);
    assert.deepEqual(errors, []);
    await p.close();
    console.log(width, 'PASS five repeated DECJZ passages and source-bound physics gate');
  }
} finally {
  await b.close();
}
