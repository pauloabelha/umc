import assert from 'node:assert/strict';
import {chromium} from 'playwright';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:5173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const page = await browser.newPage({viewport: {width, height: 900}, hasTouch: width === 390});
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.goto(base + '/');
    await page.locator('#physical-scope canvas').waitFor();
    const structure = page.locator('#component-book');
    const semantics = page.locator('#component-semantics');
    const toggle = (panel) => panel.locator(':scope > summary').click();
    const select = (chapter) => page.selectOption('#chapter-picker', chapter);
    const child = (part) => structure.locator('[data-child="' + part + '"]').click();
    const mode = async (name) => {
      const button=semantics.locator('[data-mode=' + name + ']');
      await button.waitFor({state:'attached'});
      for(let attempt=0;attempt<3 && !(await button.isVisible());attempt++){
        const summary=semantics.locator('.audit-modes summary');
        await summary.click();
        await page.waitForTimeout(120);
      }
      await button.click();
    };
    const rows = async () => {
      await semantics.locator('tbody').waitFor();
      assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
      return semantics
        .locator('tbody tr')
        .evaluateAll((rs) => rs.map((r) => Array.from(r.cells, (td) => td.textContent)));
    };

    // A leaf is inspectable without first expanding its structure.
    await select('direct-bit');
    assert.match(await structure.locator('summary').first().innerText(), /Leaf/);
    await toggle(semantics);
    assert.equal(await structure.getAttribute('open'), null);
    assert.deepEqual(await rows(), [['in: M','0','1','right: M'],['in: M','1','0','left: M']]);
    await mode('single');
    assert.deepEqual(await rows(), [
      ['in', 'B', '0', 'right', 'B', '1', '1'],
      ['in', 'C', '0', 'right', 'C', '1', '1'],
      ['in', 'B', '1', 'left', 'B', '0', '1'],
      ['in', 'C', '1', 'left', 'C', '0', '1'],
    ]);
    await mode('together');
    const cases = await rows();
    assert(cases.some((r) => r[1] === 'B + C' && r[3] === 'Order required'));
    assert(cases.some((r) => r[1] === 'B → C' && r[2] === '0' && r[4] === 'C + B'));
    assert(cases.some((r) => r[1] === 'C → B' && r[2] === '0' && r[4] === 'B + C'));
    await mode('idle');
    assert((await rows()).every((r) => r[1] === '∅' && r[4] === '∅' && r[2] === r[5]));

    await select('merge');
    assert.equal(await semantics.getAttribute('open'), null);
    await toggle(structure);
    await toggle(semantics);
    await mode('together');
    assert((await rows()).some((r) => r[0] === 'left + right' && r[1] === 'B + C' && r[4] === 'B + C'));
    await child('merge0/bowl');
    assert.equal(
      await semantics.locator('#component-function').getAttribute('data-node'),
      'merge0/bowl',
    );
    assert.match(await structure.locator('summary').first().innerText(), /Leaf/);
    await structure.locator('nav button').first().click();
    assert.match(await structure.locator('summary').first().innerText(), /Composite/);
    assert.equal(await semantics.locator('#component-function').getAttribute('data-node'), 'merge0');
    await toggle(structure);
    assert(await semantics.locator('table').isVisible());

    await select('barrel');
    await toggle(structure);
    await child('B/tray');
    await toggle(semantics);
    await mode('single');
    const tray = await rows();
    assert(tray.some((r) => r[1] === 'B' && r[2] === 'empty' && r[4] === '∅' && r[5] === 'B'));
    assert(tray.some((r) => r[1] === 'C' && r[2] === 'B' && r[4] === 'B + C' && r[5] === 'empty'));
    await mode('together');
    assert((await rows()).some((r) => r[3] === 'Mixed pair required'));

    await select('direct-loop');
    await toggle(structure);
    await toggle(semantics);
    await mode('single');
    assert(
      (await rows()).every(
        (r) => r[6].startsWith('↺') && r[5] === 1 - Number(r[2]) + '\nA.in · ' + r[1],
      ),
    );
    await structure.locator('[data-child$="-supports"]').click();
    for (const part of ['support-1', 'seat-1']) {
      await child(part);
      assert.deepEqual(await rows(), [['∅', '∅', '–', '∅', '∅', '–', '1']]);
      assert.equal(await semantics.locator('[data-mode]').count(), 0);
      await structure.locator('nav button').last().click();
    }

    await select('bit');
    await toggle(semantics);
    await mode('single');
    assert((await rows()).every((r) => r[2] === 'loaded' && r[5].includes(' · ' + r[1])));

    const chapters = await page
      .locator('#chapter-picker option')
      .evaluateAll((os) => os.map((o) => o.value));
    assert.equal(new Set(chapters).size, 29);
    const optimizer = page.locator('#optimizer');
    for (const id of chapters) {
      if (['rf-bit','rf-decjz','shared-from-rf'].includes(id)) continue; // RF-specific browser suite covers these.
      await select(id);
      await toggle(structure);
      await structure.locator('dl').first().waitFor();
      await toggle(semantics);
      assert((await rows()).length > 0, id);
      if (id === 'simple-loop') {
        await mode('single');
        assert((await rows()).every((r) => r[5] === 'elevator.in · ' + r[1]));
        await mode('idle');
        assert.deepEqual(await rows(), [['∅', '∅', '–', '∅', '∅', '–', '1']]);
      }
      if (
        [
          'direct-shared',
          'direct-decjz',
          'direct-fixed-counter',
          'direct-bidirectional',
          'bit',
          'decjz',
        ].includes(id)
      )
        assert.match(await semantics.innerText(), /Only one C at a time/);
      if (await semantics.locator('[data-mode=together]').count()) {
        await mode('together');
        assert((await rows()).length > 0, id);
      }
      await semantics.locator('[data-action=live]').click();
      const experiment = semantics.locator('.component-run');
      const command = (name) => experiment.locator('[data-action=' + name + ']').click();
      const state = () => experiment.locator('.cf-core').textContent();
      const initial = await state();
      await command('run');
      const result = await experiment.locator('output').innerText();
      assert.match(result, /^(waiting|pass|ready|running) · \d+ rounds?$/, id);
      console.log(width, id, result);
      if (id === 'direct-bit') {
        assert.match(await state(), /0→1/);
        await command('run');
        assert.match(await state(), /1→0/);
      } else if (id === 'direct-decjz') {
        const zero = experiment.locator('[data-port=zero] [data-material=C]');
        assert.equal(await zero.count(), 1);
        await command('run');
        assert.equal(await zero.count(), 1);
      } else if (id === 'barrel') {
        await experiment.locator('select').selectOption('C');
        await command('run');
        assert.equal(await experiment.locator('.cf-out [data-token]').count(), 2);
      }
      await command('reset');
      assert.equal(await state(), initial);
      await toggle(optimizer);
      await optimizer.locator('p').first().waitFor();
      assert.equal(await page.locator('#component-panels > details[open]').count(), 3, id);
      assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), id);
      assert.deepEqual(errors, [], id);
    }
    assert.deepEqual(errors, []);
    console.log(width, chapters.length, 'chapters · Structure, Semantics and Wiring optimization PASS');
    await page.close();
  }
} finally {
  await browser.close();
}
