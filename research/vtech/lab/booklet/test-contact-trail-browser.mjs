import assert from 'node:assert/strict';
import {chromium} from 'playwright';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:4173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const page = await browser.newPage({viewport: {width, height: 915}});
    await page.goto(
      base + '/research/vtech/lab/booklet/index.html?lesson=direct-shared&returns=shared&layer=umc',
    );
    await page.locator('#component-semantics > summary').click();
    await page.locator('#component-function [data-action=live]').click();
    const run = page.locator('.component-run');
    const click = (action) => run.locator('[data-action=' + action + ']').click();
    const panel = run.locator('details');
    const entries = panel.locator('li');
    assert(await panel.isHidden());
    await run.locator('[data-field=S]').selectOption('');
    await run.locator('[data-field=L]').selectOption('C');
    await click('run');
    assert(await panel.isVisible());
    assert(!(await panel.evaluate((d) => d.open)));
    await panel.locator('summary').click();
    const rows = await entries.allTextContents();
    assert.equal(rows.length, 69);
    assert(
      rows.some((row) => row.includes('B/tray') && row.includes('helper@') && row.includes('input-1')),
    );
    assert.match(rows.at(-1), /^R48B\/tray.*B helper@direct-shared→held$/);
    assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
    await click('step');
    assert.match(await entries.first().textContent(), /^R49/);
    await click('reset');
    assert(await panel.isHidden());
    await click('step');
    assert.match(await entries.first().textContent(), /^R1/);
    await page.close();
    console.log(width, 'PASS 69 leaf contacts across 48 rounds, marble identities, step and reset');
  }
} finally {
  await browser.close();
}
