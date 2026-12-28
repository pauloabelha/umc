import {chromium} from 'playwright';
import assert from 'node:assert/strict';
const b = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  const p = await b.newPage({viewport: {width: 390, height: 900}}),
    errors = [];
  p.on('pageerror', (e) => errors.push(e.message));
  await p.goto(
    (process.env.UMC_URL ?? 'http://127.0.0.1:5210') +
      '/research/vtech/lab/booklet/index.html?mechanism=barrel',
  );
  await p.locator('[data-layer=physics]').click();
  const scope = p.locator('#mechanism-physical-view');
  await p.waitForFunction(
    () => document.querySelector('#mechanism-physical-view').dataset.result === 'ready',
  );
  const material = scope.locator('[data-field=material]');
  const run = scope.getByRole('button', {name: 'Run', exact: true});
  for (let pair = 1; pair <= 2; pair++) {
    await material.selectOption(pair === 1 ? 'B' : 'C');
    await run.click();
    await p.waitForFunction(
      () => document.querySelector('#mechanism-physical-view').dataset.result === 'waiting',
      null,
      {timeout: 20000},
    );
    assert.equal(await material.inputValue(), pair === 1 ? 'C' : 'B');
    assert.equal(await material.locator('option:not(:checked):disabled').count(), 1);
    await run.click();
    await p.waitForFunction(
      () => ['pass', 'fail'].includes(document.querySelector('#mechanism-physical-view').dataset.result),
      null,
      {timeout: 45000},
    );
    assert.equal(await scope.getAttribute('data-result'), 'pass');
    assert.equal(await scope.getAttribute('data-pairs'), String(pair));
  }
  await p.screenshot({path: '/tmp/m18-mobile.png', fullPage: true});
  assert.deepEqual(errors, []);
  console.log('BARREL · mobile · two mixed pairs in both orders, no reset');
} finally {
  await b.close();
}
