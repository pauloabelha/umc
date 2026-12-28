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
        '/research/vtech/lab/booklet/index.html?mechanism=merge',
    );
    await p.getByRole('button', {name: 'VTech physics'}).click();
    const scope = p.locator('#mechanism-physical-view');
    await p.waitForFunction(
      () => document.querySelector('#mechanism-physical-view').dataset.result === 'ready',
    );
    for (let i = 1; i <= 6; i++) {
      await scope.getByRole('button', {name: i % 2 ? 'Drop left' : 'Drop right'}).click();
      await p.waitForFunction(
        (i) =>
          document.querySelector('#mechanism-physical-view').dataset.drops === String(i) ||
          document.querySelector('#mechanism-physical-view').dataset.result === 'fail',
        i,
        {timeout: 30000},
      );
      assert.equal(await scope.getAttribute('data-result'), 'pass');
    }
    if (width === 390) await p.screenshot({path: '/tmp/merge-mobile.png', fullPage: true});
    assert.deepEqual(errors, []);
    await p.getByRole('button', {name: 'Return to semantics'}).click();
    assert(await p.locator('#mechanism-diagram').isVisible());
    await p.close();
    console.log(width, 'PASS alternating physical entry, common outlet, no reset');
  }
} finally {
  await b.close();
}
