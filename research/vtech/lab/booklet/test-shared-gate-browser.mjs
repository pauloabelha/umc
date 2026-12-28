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
        '/research/vtech/lab/booklet/index.html?lesson=direct-shared',
    );
    await p.locator('[data-layer=physics]').click();
    const scope = p.locator('#physical-scope');
    assert.match(await scope.innerText(), /No connected physics assembly yet/);
    for (const label of ['3 × M-08 rocker', '1 × M-18 barrel', '3 × M-56 sorter', '5 × merge'])
      assert(await scope.getByRole('button', {name: label, exact: true}).isVisible());
    assert.match(await scope.innerText(), /20 actual semantic connections/);
    await scope.getByRole('button', {name: 'Inspect fixed wiring'}).click();
    assert.equal(await p.locator('body').getAttribute('data-execution-layer'), 'native');
    await p.locator('[data-layer=physics]').click();
    await scope.getByRole('button', {name: '5 × merge'}).click();
    assert(await p.locator('#mechanism').isVisible());
    await p.getByRole('button', {name: 'VTech physics'}).click();
    await p.waitForFunction(
      () => document.querySelector('#mechanism-physical-view').dataset.result === 'ready',
    );
    assert.deepEqual(errors, []);
    await p.close();
    console.log(width, 'PASS source-bound part inventory, wiring and physical merge navigation');
  }
} finally {
  await b.close();
}
