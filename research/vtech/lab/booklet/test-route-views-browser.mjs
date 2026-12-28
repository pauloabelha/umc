import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {viewTools} from './browser-tools.mjs';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:4173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const p = await browser.newPage({viewport: {width, height: 900}, hasTouch: width === 390});
    p.setDefaultTimeout(60000);
    const errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    const click = (parent, name) => parent.getByRole('button', {name, exact: true}).click();
    const layer = (name) => p.locator('[data-layer=' + name + ']').click();
    const fits = async () =>
      assert(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
    await p.goto(base + '/research/vtech/lab/booklet/index.html?lesson=direct-shared&returns=reference');
    await p.getByRole('button', {name: /Toggle input bit D/}).waitFor();
    const diagram = p.locator('#direct-diagram');
    await diagram.locator('[data-diagram-bit]').waitFor();
    const bit = diagram.locator('[data-diagram-bit]');
    await bit.press('Enter');
    await p.locator('#value').filter({hasText: /^1$/}).waitFor();
    assert.deepEqual(
      await diagram.locator('[data-next]').evaluateAll((ports) => ports.map((p) => +p.dataset.next)),
      [1, 1, 0],
    );
    for (const [label, out] of [
      ['Branch', 0],
      ['Blind', 2],
      ['Blind', 2],
      ['Branch', 1],
    ]) {
      const calls = await p.evaluate(() => window.__booklet.run.net.calls);
      await p.locator('#lower-controls [data-field=inlet]').selectOption(label === 'Branch' ? 'S' : 'L');
      await click(p.locator('#lower-controls'), 'Run');
      await p.waitForFunction(
        (n) => window.__booklet.run.net.calls === n + 1 && !window.__booklet.queued,
        calls,
      );
      assert.equal(await diagram.locator('[data-active=true]').getAttribute('data-out'), String(out));
    }
    await fits();
    const chooser = p.locator('#room-layout');
    assert.equal(await chooser.inputValue(), 'reference');
    for (const [layout, count] of [
      ['reference', 167],
      ['compact', 83],
    ]) {
      if (layout === 'compact') await chooser.selectOption(layout);
      for (const [name, sel] of [
        ['native', '#transport'],
        ['physics', '#physical-scope'],
      ]) {
        await layer(name);
        const host = p.locator(sel);
        const c = host.locator('canvas');
        await c.waitFor();
        assert.equal(await host.getAttribute('data-layout'), layout);
        assert.equal((await c.getAttribute('data-owners')).split(' ').length, count);
        assert.equal(await host.getAttribute('data-drops'), '0');
        assert.equal(await host.getAttribute('data-word'), '1');
        if (layout === 'compact') {
          await host.getByLabel('Simulation speed').selectOption('0.25');
          await click(host, 'Prepare');
          await click(host, 'Pause');
          await host.locator('button:enabled').filter({hasText: 'Step'}).waitFor();
          const time = () => host.getAttribute('data-time').then(Number);
          const before = await time();
          await click(host, 'Step');
          await p.waitForFunction(
            ([selector, old]) => +document.querySelector(selector).dataset.time > old,
            [sel, before],
          );
          assert(Math.abs((await time()) - before - (name === 'native' ? 1 : 1 / 960)) < 1e-8);
          await click(host, 'Reset');
          await c.waitFor();
          assert.equal(await time(), 0);
        }
        await fits();
      }
    }
    await p.selectOption('#chapter-picker', 'magnetic');
    const host = p.locator('#mechanism-physical-view');
    await layer('physics');
    await host.locator('canvas').waitFor();
    const paths = host.locator('.observed-paths');
    assert.equal(await paths.locator('polyline').count(), 0);
    for (const m of ['B', 'C']) {
      await host.locator('[data-field=material]').selectOption(m);
      await click(host, 'Run');
      await host
        .locator('output')
        .filter({hasText: m + ' →'})
        .waitFor();
      const trace = paths.locator('[data-material=' + m + ']');
      const data = await trace.getAttribute('points');
      assert(data.split(' ').length > 8 && !/NaN/.test(data));
    }
    const tick = await host.getAttribute('data-tick');
    const before = await paths.locator('polyline').first().getAttribute('points');
    await viewTools(host);
    await click(host, '2D');
    assert.notEqual(await paths.locator('polyline').first().getAttribute('points'), before);
    await click(host, 'Paths');
    await viewTools(host, false);
    assert(await paths.isHidden());
    assert.equal(await host.getAttribute('data-tick'), tick);
    await layer('native');
    assert(await p.locator('#mechanism-diagram .observed-paths').isHidden());
    await layer('physics');
    await click(host, 'Reset');
    await host.locator('canvas').waitFor();
    assert.equal(await paths.locator('polyline').count(), 0);
    await fits();
    assert.deepEqual(errors, []);
    await p.close();
    console.log(
      width,
      'PASS shared UMC repeated drops, installation selection, measured M-56 paths and reset',
    );
  }
} finally {
  await browser.close();
}
