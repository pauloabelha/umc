import {moreAction} from './browser-tools.mjs';
import {chromium} from 'playwright';
import assert from 'node:assert/strict';
const b = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox'],
});
try {
  for (const width of [390, 1440]) {
    const page = await b.newPage({viewport: {width, height: 900}}),
      errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.goto(
      (process.env.UMC_URL ?? 'http://127.0.0.1:5197') + '/research/vtech/lab/booklet/index.html',
    );
    await page.waitForFunction(() => window.__booklet);
    const picker = page.locator('#chapter-picker');
    assert(await picker.isVisible());
    assert.equal(await picker.locator('option').count(), 26);
    const circuits = await picker
      .locator('option')
      .evaluateAll(
        (items) => items.filter((item) => !['merge', 'barrel', 'magnetic'].includes(item.value)).length,
      );
    assert.equal(circuits, 23);
    for (const [id, input] of [
      ['not', 0],
      ['not', 1],
      ['direct-shared', 0],
      ['direct-decjz', 0],
      ['direct-counter', 3],
      ['adder', 11],
    ]) {
      await page.selectOption('#chapter-picker', id);
      await page.locator('[data-layer=umc]').click();
      await page.locator('#input').evaluate((node, i) => {
        node.value = i;
        node.dispatchEvent(new Event('change'));
      }, input);
      await moreAction(page, '#finish');
      await page.waitForFunction(() => window.__booklet.run.done && !window.__booklet.queued);
      const x = await page.evaluate(() => {
        let n = window.__booklet.run.net.calls;
        return {
          n,
          status: document.querySelector('#status').textContent,
          displayed: window.__booklet.displayedContacts,
          actual: window.__booklet.run.net.contacts,
          value: document.querySelector('#value').textContent,
          vars: document.querySelector('#variables').textContent,
        };
      });
      assert(x.status.startsWith('PASS'), JSON.stringify(x));
      assert.equal(x.displayed, x.actual);
      if (id === 'not') assert.equal(x.value, String(1 - input));
      console.log(width, id, input, x.status, x.displayed, x.value, x.vars);
    }
    assert.equal(errors.length, 0, errors.join(';'));
    assert(
      await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1),
      'horizontal overflow',
    );
    await page.close();
  }
} finally {
  await b.close();
}
