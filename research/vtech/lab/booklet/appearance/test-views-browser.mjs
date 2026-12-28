import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {viewTools} from '../browser-tools.mjs';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:4173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});

// Sample rendered pixels, not a label or the presence of a canvas.
async function frame(canvas, expected) {
  const result = await canvas.evaluate(async (c) => {
    await new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done)));
    const copy = document.createElement('canvas');
    copy.width = 128;
    copy.height = 96;
    const g = copy.getContext('2d');
    g.drawImage(c, 0, 0, copy.width, copy.height);
    const pixels = g.getImageData(0, 0, copy.width, copy.height).data;
    let ink = 0,
      hash = 0;
    for (let i = 0; i < pixels.length; i += 4) {
      const r = pixels[i],
        green = pixels[i + 1],
        b = pixels[i + 2];
      if (Math.max(r, green, b) - Math.min(r, green, b) > 40) ink++;
      hash = (Math.imul(hash, 31) ^ ((r << 16) | (green << 8) | b)) | 0;
    }
    return {ink, hash, mode: c.dataset.appearance};
  });
  assert.equal(result.mode, expected);
  assert(result.ink > 50, 'Empty ' + expected + ' view');
  return result.hash;
}

try {
  for (const width of [390, 1440]) {
    const page = await browser.newPage({viewport: {width, height: 930}, hasTouch: width === 390});
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.goto(base + '/research/vtech/lab/booklet/index.html?lesson=direct-bit');
    for (const name of ['bit', 'loop', 'counter', 'inc', 'dec']) {
      await page.selectOption('#chapter-picker', 'direct-' + name);
      let owners;
      for (const layer of ['physics', 'native']) {
        await page.locator('[data-layer=' + layer + ']').click();
        const host = page.locator(
          layer === 'physics'
            ? '#physical-scope'
            : ['loop', 'counter'].includes(name)
              ? '#transport'
              : '#stock-view',
        );
        const canvas = host.locator('canvas');
        await canvas.waitFor();
        const button = (label) => host.getByRole('button', {name: label, exact: true});
        const state = () => host.evaluate((el) => ({...el.dataset}));
        const initial = await state();
        const ids = await canvas.getAttribute('data-owners');
        assert(ids);
        owners ??= ids;
        assert.equal(ids, owners);
        const parts = await frame(canvas, 'parts');
        const seen = new Set([parts]);
        await viewTools(host);
        for (const label of ['Inside', 'Colliders', 'Cubes']) {
          await button(label).click();
          seen.add(await frame(canvas, label.toLowerCase()));
          assert.equal(await canvas.getAttribute('data-owners'), ids);
        }
        assert.equal(seen.size, 4, name + ' views must be visually distinct');
        await button('Cubes').click();
        await viewTools(host, false);
        assert.equal(await frame(canvas, 'parts'), parts, 'Return to the same camera and pose');
        assert.deepEqual(await state(), initial);
        assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
        console.log(width, name, layer, 'parts, inside, colliders and cubes');
      }
    }
    assert.deepEqual(errors, []);
    await page.close();
  }
} finally {
  await browser.close();
}
