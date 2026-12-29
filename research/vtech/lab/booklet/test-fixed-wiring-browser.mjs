import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import chapters from './chapters.json' with {type: 'json'};
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox'],
});
const root = process.env.UMC_URL ?? 'http://127.0.0.1:5197';
try {
  for (const width of [390, 1440]) {
    const page = await browser.newPage({viewport: {width, height: 1000}}),
      errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.goto(root + '/research/vtech/lab/booklet/index.html?lesson=direct-fixed-counter');
    await page.waitForFunction(() => window.__booklet);
    const checkChapter = async (id) => {
      assert.equal(
        await page.locator('#chapter').getAttribute('href'),
        '/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=' + chapters[id][0],
      );
    };
    await checkChapter('direct-fixed-counter');
    for (let i = 0; i < 8; i++) {
      await page.locator('#input').evaluate((node, i) => {
        node.value = i;
        node.dispatchEvent(new Event('change'));
      }, i);
      const o = await page.evaluate(() => {
        let k = 0;
        while ((!window.__booklet.run.done || window.__booklet.queued) && k++ < 1000)
          document.getElementById('cross').click();
        return {
          done: window.__booklet.run.done,
          calls: window.__booklet.run.net.calls,
          value: +document.querySelector('#value').textContent,
          exit: window.__booklet.run.net.cursor,
          rooms: +document.querySelector('#net').dataset.roomCount,
          status: document.querySelector('#status').textContent,
        };
      });
      const n = i >> 1,
        dec = i % 2 === 1;
      assert(o.done && o.status.startsWith('PASS'));
      assert.equal(o.rooms, 6);
      assert.equal(o.value, dec ? Math.max(0, n - 1) : (n + 1) % 4);
      assert.equal(o.exit, dec ? (n === 0 ? -4 : -5) : n === 3 ? -3 : -2);
      assert.equal(
        o.calls,
        [
          [2, 12],
          [4, 2],
          [2, 4],
          [8, 2],
        ][n][i % 2],
      );
    }
    for (const id of ['direct-bidirectional', 'not', 'dec', 'simple-loop']) {
      await page.selectOption('#chapter-picker', id);
      await checkChapter(id);
    }
    await page.goto(root + '/research/vtech/papers/umc-course/DECJZ.html');
    for (let n = 0; n < 4; n++) {
      await page.locator('.words button').nth(n).click();
      await page.evaluate(() => {
        let n = 0;
        while (!document.getElementById('play').disabled && n++ < 50)
          document.getElementById('next').click();
      });
      assert.equal(
        await page.locator('#word').textContent(),
        Math.max(0, n - 1)
          .toString(2)
          .padStart(2, '0'),
      );
      assert.equal(
        await page.locator('#title').textContent(),
        n === 0 ? 'Second release at B · ZERO' : 'DECREMENTED',
      );
    }
    assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
    assert.equal(errors.length, 0, errors.join(';'));
    console.log(width, 'PASS six-switch model, exact chapter links, all four story inputs');
    await page.close();
  }
} finally {
  await browser.close();
}
