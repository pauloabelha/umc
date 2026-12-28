import {chromium} from 'playwright';
import assert from 'node:assert/strict';
const b = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const p = await b.newPage({viewport: {width, height: 900}}),
      errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(
      (process.env.UMC_URL ?? 'http://127.0.0.1:5210') +
        '/research/vtech/lab/booklet/index.html?lesson=direct-shared',
    );
    let owners;
    for (const [layer, selector] of [
      ['native', '#transport'],
      ['physics', '#physical-scope'],
    ]) {
      await p.locator('[data-layer=' + layer + ']').click();
      const box = p.locator(selector);
      const button = (name) => box.getByRole('button', {name, exact: true});
      const canvas = box.locator('canvas');
      await canvas.waitFor({timeout: 60000});
      const parts = await canvas.getAttribute('data-owners');
      assert(parts.includes('D') && parts.includes('C-lift'));
      if (owners) assert.equal(owners, parts);
      owners = parts;
      await button('All tracks').click();
      assert.equal(await canvas.getAttribute('data-framing'), 'all');
      await button('All tracks').click();
      await box.getByLabel('Simulation speed').selectOption(layer === 'native' ? '64' : 'max');
      await button('Place B').click();
      await p.waitForFunction(
        (sel) => document.querySelector(sel).dataset.result === 'waiting',
        selector,
        {timeout: 60000},
      );
      const initial = Number(await box.getAttribute('data-word'));
      for (const [index, op] of (layer === 'native'
        ? ['Branch', 'Blind', 'Blind', 'Branch']
        : width === 390
          ? ['Blind', 'Blind', 'Branch', 'Branch']
          : ['Branch', 'Branch']
      ).entries()) {
        console.log(width, layer, index, op);
        await button(op).click();
        await p.waitForFunction(
          ([sel, n]) => {
            const d = document.querySelector(sel).dataset;
            return d.result === 'fail' || Number(d.drops) === n;
          },
          [selector, index + 1],
          {timeout: 240000},
        );
        assert.equal(await box.getAttribute('data-result'), 'pass');
        const expected = initial ^ (index + 1) % 2;
        assert.equal(Number(await box.getAttribute('data-word')), expected);
        assert.equal(await box.getAttribute('data-out'), op === 'Branch' ? String(expected) : 'Lexit');
      }
      await p.screenshot({path: '/tmp/shared-' + layer + '-' + width + '.png'});
    }
    const scope = p.locator('#physical-scope');
    for (const label of ['3 × M-08 rocker', '1 × M-18 barrel', '3 × M-56 sorter', '5 × merge'])
      assert(await scope.getByRole('button', {name: label, exact: true}).isVisible());
    assert.match(await scope.innerText(), /20 actual semantic connections/);
    await scope.getByRole('button', {name: 'Inspect fixed wiring'}).click();
    assert.equal(await p.locator('body').getAttribute('data-execution-layer'), 'native');
    await p.locator('[data-layer=physics]').click();
    await scope.getByRole('button', {name: '5 × merge'}).click();
    assert(await p.locator('#mechanism').isVisible());
    await p.getByRole('button', {name: 'VTech physics'}).click();
    await p.waitForFunction(
      () => document.querySelector('#mechanism-physical-view').dataset.result === 'ready',
    );
    assert.deepEqual(errors, []);
    await p.close();
    console.log(
      width,
      'PASS installed IDs, room requests, retained B, wiring and physical merge navigation',
    );
  }
} finally {
  await b.close();
}
