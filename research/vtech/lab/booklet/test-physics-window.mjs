import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {viewTools} from './browser-tools.mjs';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:5210';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});

async function verifyCanvas(canvas) {
  assert(await canvas.isVisible());
  const pixels = await canvas.evaluate((c) => {
    const s = document.createElement('canvas');
    s.width = 96;
    s.height = 64;
    const g = s.getContext('2d');
    g.drawImage(c, 0, 0, 96, 64);
    const data = g.getImageData(0, 0, 96, 64).data;
    let saturated = 0;
    for (let i = 0; i < data.length; i += 4) {
      const rgb = data.slice(i, i + 3);
      if (Math.max(...rgb) - Math.min(...rgb) > 35 && data[i + 3] > 128) saturated++;
    }
    return saturated;
  });
  assert(pixels > 8, 'No material or receiver in the rendered canvas');
}
const diagrams = ['#mechanism-diagram', '#mechanism-physical-view'];
const result = (p, selector, desired) =>
  p.waitForFunction(
    ([sel, desired]) => document.querySelector(sel)?.dataset.result === desired,
    [selector, desired],
    {timeout: 16000},
  );

try {
  for (const width of [390, 1440]) {
    const page = await browser.newPage({viewport: {width, height: 900}}),
      errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.goto(base + '/research/vtech/lab/booklet/index.html?mechanism=merge');
    for (const id of ['merge', 'barrel', 'magnetic']) {
      if (id !== 'merge') await page.locator('#chapter-picker').selectOption(id);
      for (const sel of diagrams) {
        const live = sel === diagrams[1],
          host = page.locator(sel);
        if (live) await page.locator('[data-layer=physics]').click();
        const byName = (name) => host.getByRole('button', {name, exact: true});
        await result(page, sel, 'ready');
        const canvas = host.locator('canvas');
        await canvas.waitFor();
        await verifyCanvas(canvas);
        await viewTools(host);
        await byName('2D').click();
        await byName('Cubes').click();
        await verifyCanvas(canvas);
        assert(Number(await canvas.getAttribute('data-cells')) > 0);
        await byName('3D').click();
        await byName('Cubes').click();
        await host.locator('[data-part]').first().click();
        assert.equal(await host.locator('[data-part][aria-pressed=true]').count(), 1);
        await byName('Fit').click();
        await byName('Follow marble').click();
        await viewTools(host, false);
        await host.getByRole('combobox', {name: 'Speed'}).selectOption('0.25');
        const first = id === 'merge' ? 'Drop left' : 'Drop B',
          second = id === 'merge' ? 'Drop right' : 'Drop C';
        // Trigger adjacent UI events in one browser task so a fast headless
        // clock cannot complete the short trajectory between driver calls.
        assert(await byName(first).isVisible());
        await byName(first).evaluate((b) => {
          b.click();
          const pause = [...b.parentElement.querySelectorAll('button')].find(
            (b) => b.textContent === 'Pause',
          );
          if (!pause || pause.disabled) throw Error('Pause unavailable');
          pause.click();
        });
        const tick = Number(await host.getAttribute('data-tick'));
        await byName('Step').click();
        assert.equal(Number(await host.getAttribute('data-tick')), tick + 1);
        await host.getByRole('combobox', {name: 'Speed'}).selectOption('4');
        if ((await host.getAttribute('data-result')) === 'running') await byName('Play').click();
        await result(page, sel, id === 'barrel' ? 'waiting' : 'pass');
        for (const [i, label] of [second, second, first].entries()) {
          if (id === 'merge')
            await host.getByRole('combobox', {name: 'Marble'}).selectOption(i === 2 ? 'B' : 'C');
          await byName(label).click();
          await result(page, sel, id === 'barrel' && i === 1 ? 'waiting' : 'pass');
        }
        assert.equal(await host.getAttribute('data-drops'), id === 'barrel' ? '2' : '4');
        assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
        assert.deepEqual(errors, []);
        if (live) {
          await page.locator('[data-layer=native]').click();
          assert.equal(
            await page.locator(diagrams[0]).getAttribute('data-drops'),
            id === 'barrel' ? '2' : '4',
          );
          await page.locator('[data-layer=physics]').click();
          assert.equal(await host.getAttribute('data-drops'), id === 'barrel' ? '2' : '4');
          await byName('Reset').click();
          await result(page, sel, 'ready');
          assert.equal(await host.getAttribute('data-drops'), '0');
          await verifyCanvas(canvas);
        }
        console.log(
          width,
          id,
          live ? 'Rapier' : 'semantics',
          '4 drops, visible canvas, controls and retention PASS',
        );
      }
    }
    await page.close();
  }
} finally {
  await browser.close();
}
