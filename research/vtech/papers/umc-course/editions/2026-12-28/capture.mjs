// Export the initial 3D physics canvases from a local production build. Requires ImageMagick 7.
// Run from the repo root with OUT set to the target image directory.
// npm run preview -- --host 127.0.0.1
// OUT=images node capture.mjs [lesson ...]
import {createRequire} from 'node:module';
import {writeFileSync, mkdirSync} from 'node:fs';
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
const {chromium} = createRequire(process.cwd() + '/package.json')('playwright');
const base = process.env.UMC_URL || 'http://127.0.0.1:4173';
const out = process.env.OUT || 'images';
mkdirSync(out, {recursive: true});
const counts = {
  'direct-bit': 1,
  'direct-inc': 3,
  'direct-dec': 3,
  'simple-loop': 9,
  'direct-loop': 59,
  'direct-counter': 44,
  barrel: 2,
  merge: 3,
  magnetic: 3,
  'direct-shared': 45,
  'direct-decjz': 125,
};
const ids = process.argv.length > 2 ? process.argv.slice(2) : Object.keys(counts);
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const id of ids) {
    const page = await browser.newPage({viewport: {width: 1600, height: 1100}, deviceScaleFactor: 1.5});
    try {
      page.setDefaultTimeout(60000);
      const errors = [];
      page.on('pageerror', (e) => errors.push(e.message));
      await page.goto(base + '/research/vtech/lab/booklet/index.html?lesson=' + id + '&layer=physics');
      const canvas = page.locator('#circuit-window canvas:visible');
      await canvas.waitFor();
      assert.equal(await page.inputValue('#chapter-picker'), id);
      assert.equal(await page.getAttribute('body', 'data-execution-layer'), 'physics');
      const {data, ...info} = await canvas.evaluate(async (c, id) => {
        // Increase only the available paper area. The ordinary resize observer
        // handles framing, and the live renderer supplies all camera and part data.
        const host = c.parentElement;
        for (const [key, value] of Object.entries({
          width: '1540px',
          height: '1170px',
          'min-height': '1170px',
          'max-height': 'none',
          'max-width': 'none',
        }))
          host.style.setProperty(key, value, 'important');
        await new Promise((r) =>
          requestAnimationFrame(() => requestAnimationFrame(() => requestAnimationFrame(r))),
        );
        if (c.dataset.shown && c.dataset.shown !== c.dataset.owners) throw Error('Partial view');
        const ctx = document.createElement('canvas').getContext('2d', {willReadFrequently: true});
        ctx.canvas.width = c.width;
        ctx.canvas.height = c.height;
        ctx.drawImage(c, 0, 0);
        const a = ctx.getImageData(0, 0, c.width, c.height).data;
        let left = c.width,
          top = c.height,
          right = 0,
          bottom = 0;
        for (let i = 0; i < a.length; i += 4) {
          if (a[i] === a[0] && a[i + 1] === a[1] && a[i + 2] === a[2]) continue;
          const x = (i / 4) % c.width,
            y = Math.floor(i / 4 / c.width);
          left = Math.min(left, x);
          top = Math.min(top, y);
          right = Math.max(right, x);
          bottom = Math.max(bottom, y);
        }
        const pad = 15;
        const margin = Math.min(left, top, c.width - 1 - right, c.height - 1 - bottom);
        if (margin < pad || right - left < 300 || bottom - top < 200)
          throw Error('Blank or clipped assembly');
        const trimmed = document.createElement('canvas');
        trimmed.width = right - left + 1 + pad * 2;
        trimmed.height = bottom - top + 1 + pad * 2;
        const target = trimmed.getContext('2d');
        target.imageSmoothingQuality = 'high';
        target.drawImage(ctx.canvas, pad - left, pad - top);
        return {
          margin,
          bg: Array.from(a.slice(0, 3)),
          owners: c.dataset.owners.split(' ').length,
          width: trimmed.width,
          height: trimmed.height,
          data:
            id === 'direct-dec' ? trimmed.toDataURL('image/jpeg', 0.95) : trimmed.toDataURL('image/png'),
        };
      }, id);
      assert.deepEqual(errors, []);
      if (counts[id]) assert.equal(info.owners, counts[id]);
      writeFileSync(
        out + '/' + id + '.jpg',
        execFileSync(
          'magick',
          [
            '-',
            '-resize',
            '1050x1050',
            '-strip',
            '-sampling-factor',
            '4:2:0',
            '-quality',
            '84',
            '-interlace',
            'Plane',
            'jpeg:-',
          ],
          {input: Buffer.from(data.split(',')[1], 'base64')},
        ),
      );
      console.log(id, JSON.stringify(info));
    } finally {
      await page.close();
    }
  }
} finally {
  await browser.close();
}
