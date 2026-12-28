import {chromium} from 'playwright';
import assert from 'node:assert/strict';
const b = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440])
    for (const op of ['inc', 'dec']) {
      const p = await b.newPage({viewport: {width, height: 900}}),
        errors = [];
      p.on('pageerror', (e) => errors.push(e.message));
      await p.goto(
        (process.env.UMC_URL ?? 'http://127.0.0.1:5210') +
          '/research/vtech/lab/booklet/index.html?lesson=direct-' +
          op,
      );
      const scope = p.locator('#physical-scope'),
        drop = scope.getByRole('button', {name: 'Run', exact: true});
      await drop.waitFor();
      await p.waitForFunction(
        () => document.querySelector('#physical-scope').dataset.result === 'ready',
      );
      let word = Number(await scope.getAttribute('data-word'));
      for (let i = 1; i <= 4; i++) {
        await drop.click();
        await p.waitForFunction(
          (i) =>
            document.querySelector('#physical-scope').dataset.drops === String(i) ||
            document.querySelector('#physical-scope').dataset.result === 'fail',
          i,
          {timeout: 45000},
        );
        assert.equal(await scope.getAttribute('data-result'), 'pass');
        word = (word + (op === 'inc' ? 1 : 3)) % 4;
        assert.equal(+(await scope.getAttribute('data-word')), word);
      }
      if (width === 390 && op === 'inc') {
        await p.screenshot({path: '/tmp/ripple-mobile.png', fullPage: true});
      }
      assert.deepEqual(errors, []);
      assert(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
      console.log(width, op, 'PASS 4 repeated drops');
      await p.close();
    }
} finally {
  await b.close();
}
