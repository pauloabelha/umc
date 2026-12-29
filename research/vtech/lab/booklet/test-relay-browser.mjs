import chapters from './chapters.json' with {type: 'json'};
import assert from 'node:assert/strict';
import {chromium} from 'playwright';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:4173';
const url = base + '/research/vtech/lab/booklet/index.html?lesson=direct-shared&layer=umc&returns=relay';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});

try {
  for (const width of [390, 1440]) {
    const page = await browser.newPage({viewport: {width, height: 900}});
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    page.setDefaultTimeout(8000);
    const stage = page.locator('.room-map:visible');
    const action = (name) => stage.locator('[data-action=' + name + ']').click();
    const pick = (field, value) => stage.locator('[data-field=' + field + ']').selectOption(value);
    const layer = (id) => page.locator('[data-layer=' + id + ']').click();
    async function finish() {
      await stage.locator('.more-actions summary').click();
      await action('finish');
    }
    async function steps(n) {
      for (let i = 0; i < n; i++) await action('step');
    }
    async function check(steps, pose, exit, ready, B, C) {
      const actual = await stage.evaluate((s) => {
        const at = (id) => s.querySelector('.beads g.' + id)?.dataset.at ?? null;
        const {steps, pose, exit, ready} = s.dataset;
        return [+steps, +pose, exit, ready === 'true', at('B'), at('C')];
      });
      assert.deepEqual(actual, [steps, pose, exit, ready, B, C]);
      assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
    }
    await page.goto(url);
    await stage.waitFor();
    assert.equal(await stage.locator('[data-wire]').count(), 14);
    assert.equal(await page.locator('#chapter').textContent(), 'PDF · ' + chapters['direct-shared'].at(-1));
    assert((await stage.locator('svg').boundingBox()).height > 280);
    await check(0, 0, '', true, 'B1', null);
    await steps(2);
    await check(2, 0, '', false, 'X1', 'B2');
    await steps(2);
    await check(4, 1, '', false, 'S1', 'B2');
    await steps(3);
    await check(7, 1, '2', false, 'X2', 'Lexit');
    assert.match(await stage.locator('.room-key').innerText(), /Returning/);
    await steps(1);
    await check(8, 1, '2', true, 'B1', 'Lexit');
    await pick('inlet', 'S');
    await finish();
    await check(2, 0, '0', true, 'B1', '0');
    await pick('inlet', 'L');
    await pick('priority', 'B');
    await steps(4);
    await check(4, 1, '', false, 'B2', 'X1');
    await finish();
    assert.equal(await stage.getAttribute('data-requests'), '3');
    await action('reset');
    await check(0, 0, '', true, 'B1', null);
    await action('run');
    await action('pause');
    await stage.locator('[aria-label="Simulation speed"]').selectOption('5');
    await action('resume');
    await page.locator('.room-map:visible[data-ready="true"]').waitFor();
    await check(8, 1, '2', true, 'B1', 'Lexit');

    await layer('native');
    assert.equal(await stage.locator('[data-wire]').count(), 18);
    await steps(11);
    await check(11, 1, '', false, 'join3', 'B2');
    await finish();
    await check(20, 1, '2', true, 'B1', 'Lexit');
    await finish();
    await check(22, 0, '2', true, 'B1', 'Lexit');
    await stage.locator('.observations summary').click();
    assert.match(await stage.locator('ol').innerText(), /B2\/tray/);
    await layer('physics');
    assert.equal(await page.locator('#physics-status').textContent(), 'Unbuilt');
    assert.equal(await page.locator('canvas:visible, .room-map:visible').count(), 0);
    await layer('umc');
    await check(8, 1, '2', true, 'B1', 'Lexit');
    await page.locator('#component-book > summary').click();
    await page.locator('#component-contract [data-child=B2]').waitFor();
    assert.match(await page.locator('#component-contract').innerText(), /B2/);
    await page.locator('#component-semantics > summary').click();
    await page.locator('#component-function dl').waitFor();
    assert.match(await page.locator('#component-function').innerText(), /Lexit/);
    await page.locator('#room-layout').selectOption('shared');
    await page.locator('#inspect-flow').click();
    assert.equal(await stage.locator('[data-wire]').count(), 15);
    assert.equal(await page.locator('#chapter').textContent(), 'PDF · ' + chapters['direct-shared'][0]);
    await page.locator('#input-editor .input-bit').click();
    await check(0, 1, '', true, 'B', null);
    await finish();
    await check(12, 0, '2', true, 'B', 'Lexit');
    await stage.locator('.back-to-interface').click();
    await page.locator('#inspect-flow').click();
    await check(12, 0, '2', true, 'B', 'Lexit');
    await page.locator('#room-layout').selectOption('relay');
    await check(0, 1, '', true, 'B1', null);
    assert.deepEqual(errors, []);
    await page.close();
    console.log(
      width,
      'PASS Shared bit, two move orders, repeated calls, kit, readiness, one-barrel comparison',
    );
  }
} finally {
  await browser.close();
}
