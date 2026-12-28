import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {viewTools} from './browser-tools.mjs';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const p = await browser.newPage({viewport: {width, height: 900}}),
      errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(
      (process.env.UMC_URL ?? 'http://127.0.0.1:5210') +
        '/research/vtech/lab/booklet/index.html?lesson=direct-bit',
    );
    const scope = p.locator('#physical-scope');
    const drop = scope.getByRole('button', {name: 'Run', exact: true});
    await drop.waitFor();
    await p.waitForFunction(() => document.querySelector('#physical-scope').dataset.result === 'ready');
    assert.equal(await p.locator('#mode-badge').textContent(), 'Candidate physics');
    assert.match(await p.locator('#model-scope').textContent(), /M-08 rocker/);
    for (let i = 1; i <= 5; i++) {
      await drop.click();
      await p.waitForFunction(
        (i) => document.querySelector('#physical-scope').dataset.drops === String(i),
        i,
        {timeout: 20000},
      );
      assert.equal(await scope.getAttribute('data-result'), 'pass');
      assert.equal(await scope.getAttribute('data-pose'), String(i % 2));
      assert.equal(await scope.getAttribute('data-out'), String(i % 2));
    }
    // Changing the initial state explicitly creates a fresh physical test.
    await p.locator('[data-input-bit="0:0"]').click();
    await p.waitForFunction(() => document.querySelector('#physical-scope').dataset.result === 'ready');
    assert.equal(await scope.getAttribute('data-pose'), '1');
    await drop.click();
    await p.waitForFunction(() => document.querySelector('#physical-scope').dataset.drops === '1');
    assert.equal(await scope.getAttribute('data-pose'), '0');
    if (width === 390) {
      await viewTools(scope);
      await scope.getByRole('button', {name: 'Inside'}).click();
      await viewTools(scope, false);
      await p.waitForTimeout(350);
      await p.screenshot({path: '/tmp/m08-physics-mobile.png', fullPage: true});
    }
    await p.locator('[data-layer=native]').click();
    const n = p.locator('#stock-view');
    await n.locator('canvas').waitFor();
    for (let i = 1; i <= 8; i++) {
      await p.locator('#cross').click();
      assert.equal(await n.getAttribute('data-pose'), String(1 ^ i % 2));
      assert.equal(await p.evaluate(() => window.__booklet.run.net.contacts), i);
    }
    await p.locator('[data-layer=umc]').click();
    assert(await p.locator('#direct-diagram svg').isVisible());
    assert(await p.locator('[data-layer=source]').isHidden());
    assert(await p.locator('[data-layer=isa]').isHidden());
    await p.locator('[data-layer=native]').click();
    assert(await n.locator('canvas').isVisible());
    assert.deepEqual(errors, []);
    assert(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
    console.log(width, 'PASS repeated actual physics and semantic drops');
    await p.close();
  }
} finally {
  await browser.close();
}
