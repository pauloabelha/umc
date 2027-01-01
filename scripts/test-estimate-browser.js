import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {makeExperiment} from '../src/simulator/catalog.js';
import {releaseEstimate} from '../src/simulator/estimate.js';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:5173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--enable-unsafe-swiftshader'],
});
try {
  for (const viewport of [{width: 1280, height: 900}, {width: 390, height: 844}, {width: 320, height: 700}]) {
    const page = await browser.newPage({viewport, hasTouch: viewport.width < 720});
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    const panel = page.locator('#physical-estimate');
    const value = page.locator('#estimate-value');
    const source = page.locator('#estimate-source');
    async function select(id, option) {
      await page.selectOption('#' + id, option);
      await page.waitForFunction(() => !document.querySelector('#component').disabled);
      assert.equal(await page.locator('#status').innerText(), 'Ready');
    }
    async function checkSample(component) {
      const estimate = releaseEstimate(makeExperiment({component}));
      assert.equal(estimate.source, 'sample');
      assert.ok(await panel.isVisible());
      assert.equal(await source.innerText(), 'Nominal Rapier sample');
      assert.equal(await value.innerText(),
        `${estimate.time.toFixed(3)} s · Exit port “${estimate.port}” · ${estimate.speed.toFixed(3)} m/s`);
      assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
      assert.ok(await panel.evaluate(el => el.scrollWidth <= el.clientWidth));
      assert.equal(await page.locator('#elapsed').innerText(), '0.000 s');
      assert.equal(await page.locator('#output').innerText(), '—');
    }

    await page.goto(base + '/simulator/?component=straight-track&mode=cpu');
    await panel.waitFor();
    await checkSample('straight-track');
    const initial = await value.innerText();
    await page.click('#step');
    await page.waitForFunction(() => document.querySelector('#elapsed').textContent !== '0.000 s');
    assert.equal(await value.innerText(), initial);
    await select('mode', 'semantic');
    if (viewport.width < 720) await page.click('#advanced-settings summary');
    await select('speed', '2');
    assert.equal(await page.locator('#target').innerText(), '0.500 s');
    await checkSample('straight-track');
    await select('scale', '0.5');
    assert.match(await value.innerText(), /outside the range sampled in Rapier/);
    await select('scale', '1');
    await checkSample('straight-track');
    await select('component', 'curve-track');
    await checkSample('curve-track');
    for (const component of ['ramp', 'ferry']) {
      await select('component', component);
      assert.match(await value.innerText(), /outside the range sampled in Rapier/);
      assert.ok(await source.isHidden());
    }
    await select('component', 'two-tracks');
    assert.ok(await panel.isHidden());
    assert.equal(await value.textContent(), '');
    assert.deepEqual(errors, []);
    console.log(viewport.width, 'physical estimate, live CPU, semantic timing and profile limits passed');
    await page.close();
  }
} finally {
  await browser.close();
}
