import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {benchCatalog, physicalCatalog} from '../src/simulator/catalog.js';
import {mkdir, writeFile} from 'node:fs/promises';
const base = process.env.UMC_URL ?? 'http://127.0.0.1:5173';
const legacy = process.argv.includes('--withdrawn');
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--enable-unsafe-swiftshader'],
});
const errors = [],
  checks = [];
await mkdir('artifacts/browser', {recursive: true});
try {
  const page = await browser.newPage({viewport: {width: 1280, height: 950}});
  page.on('pageerror', (e) => errors.push(e.message));
  await page.goto(base + '/simulator/?component=closed-loop&mode=semantic');
  await page.waitForFunction(() => document.querySelector('#status')?.textContent === 'Ready');
  assert.deepEqual(
    await page.locator('#component option').evaluateAll((options) => options.map((o) => o.value)),
    (legacy ? physicalCatalog : benchCatalog).map((item) => item.id),
  );
  assert.equal(await page.locator('.browser-card').count(), legacy ? 19 : benchCatalog.length);
  assert.match(await page.locator('#composition-tree').textContent(), /Level 2/);
  assert.match(await page.locator('#composition-tree').textContent(), /Level 0/);
  for (let i = 0; i < 9; i++) {
    await page.locator('#step').click();
    await page.waitForFunction(() => !document.querySelector('#step').disabled);
  }
  assert.equal(await page.locator('#output').textContent(), '1 lap');
  assert.match(await page.locator('#execution-log').innerText(), /FerryElevator.elevator/);
  checks.push('shared browser, recursive hierarchy, complete semantic ramp lap');
  await page.locator('#component').selectOption('toggle-loop');
  await page.waitForFunction(() => document.querySelector('#status').textContent === 'Ready');
  for (let i = 0; i < 22; i++) {
    await page.locator('#step').click();
    await page.waitForFunction(() => !document.querySelector('#step').disabled);
  }
  assert.equal(await page.locator('#output').textContent(), '2 laps');
  const log = await page.locator('#execution-log').innerText();
  assert.match(log, /state left → right/);
  assert.match(log, /state right → left/);
  assert.match(log, /left-entry/);
  assert.match(log, /right-entry/);
  await page.locator('#reset').click();
  await page.waitForFunction(() => document.querySelector('#status').textContent === 'Ready');
  assert.equal(await page.locator('#gate-state').textContent(), 'left');
  checks.push('both physical-topology branches, retained semantic memory and reset');
  if (legacy) {
    await page.locator('#component').selectOption('seven-instruction-lattice');
    await page.waitForFunction(() => document.querySelector('#status').textContent === 'Ready');
    assert.match(await page.locator('#composition-tree').textContent(), /Level 3/);
    assert.equal(await page.locator('#program-rows tr').count(), 7);
    await page.locator('#step').click();
    await page.waitForFunction(() => document.querySelector('#status').textContent === 'Paused');
    assert.match(await page.locator('#marble-rows').innerText(), /a-entry/);
  } else {
    // The published parts lab limits this older counter to abstract routes.
    assert.equal(await page.locator('.machine-card').count(), 0);
    await page.selectOption('#component', 'two-bit-counter');
    await page.waitForFunction(() => document.querySelector('#status').textContent === 'Ready');
    for (const mode of ['gpu', 'cpu'])
      assert(await page.locator('#mode option[value=' + mode + ']').isDisabled());
    for (const [lap, word] of ['01', '10', '11', '00'].entries()) {
      for (let i = 0; i < (lap % 2 ? 7 : 5); i++) await page.locator('#step').click();
      assert.equal(parseInt(await page.locator('#output').innerText(), 10), lap + 1);
      assert((await page.locator('#gate-state').innerText()).startsWith('B A = ' + word));
    }
    const download = page.waitForEvent('download');
    await page.locator('#download-log').click();
    assert.equal((await download).suggestedFilename(), 'umc-computation.log');
    checks.push('four retained route-only counter laps and trace export');
  }
  await page.locator('#scale').evaluate((el) => {
    el.closest('details').open = true;
  });
  await page.locator('#scale').selectOption('0.5');
  await page.reload();
  await page.waitForFunction(() => document.querySelector('#status').textContent === 'Ready');
  assert.equal(await page.locator('#scale').inputValue(), '0.5');
  checks.push('URL settings');
  await page.locator('#component').selectOption('closed-loop');
  await page.locator('#mode').selectOption('cpu');
  await page.waitForFunction(() => document.querySelector('#status').textContent === 'Ready');
  await page.locator('#run').click();
  await page.waitForFunction(
    () => parseInt(document.querySelector('#output').textContent, 10) >= 1,
    null,
    {timeout: 30000},
  );
  await page.locator('#run').click();
  await page.waitForFunction(() => document.querySelector('#status').textContent === 'Paused');
  checks.push('CPU loop in browser, live lap readout, pause');
  await page.locator('.workspace').screenshot({path: 'artifacts/browser/simulator-desktop.png'});
  await page.route('http://127.0.0.1:8792/**', (route) => route.abort());
  await page.locator('#mode').selectOption('gpu');
  await page.locator('#step').click();
  await page.waitForFunction(() => document.querySelector('#status').textContent === 'Error');
  assert.equal(await page.locator('#mode').inputValue(), 'gpu');
  assert.ok(await page.locator('#error').isVisible());
  checks.push('GPU failure remains visible without fallback');
  await page.setViewportSize({width: 390, height: 844});
  assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
  await page.screenshot({path: 'artifacts/browser/simulator-mobile.png'});
  if (!legacy) {
    await page.goto(base + '/simulator/?component=seven-instruction-lattice&mode=semantic');
    await page.waitForFunction(() => document.querySelector('#status').textContent === 'Ready');
    assert.equal(await page.inputValue('#component'), 'closed-loop');
    assert(await page.locator('#machine-dashboard').isHidden());
    await page.locator('#follow-marble').click();
    await page.locator('#step').click();
    assert.equal(await page.locator('#follow-marble').getAttribute('aria-pressed'), 'true');
    for (const name of ['machine', 'logic']) {
      await page.goto(base + '/simulator/' + name + '.html');
      assert.match(await page.locator('h1').innerText(), /withdrawn/);
      assert.equal(await page.locator('main a').getAttribute('href'), '/simulator/');
    }
    checks.push('mobile follow and explicit withdrawal of both unsupported demos');
  }
  assert.deepEqual(errors, []);
  await writeFile('artifacts/browser/results.json', JSON.stringify({passed: true, checks}, null, 2));
  console.log(checks);
} finally {
  await browser.close();
}
