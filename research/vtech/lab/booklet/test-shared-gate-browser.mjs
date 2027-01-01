import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {setPanel, viewTools} from './browser-tools.mjs';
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
        '/research/vtech/lab/booklet/index.html?lesson=direct-shared&returns=compact',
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
      assert.equal(await box.getAttribute('data-layout'), 'compact');
      assert(parts.includes('D') && parts.includes('C-lift'));
      if (owners) assert.equal(owners, parts);
      owners = parts;
      await viewTools(box);
      const sections = new Set();
      const shown = async () => (await canvas.getAttribute('data-shown')).split(' ');
      for (const label of ['Bit', 'Barrel', 'Merges', 'C', 'S0', 'S1', 'H']) {
        if (label.length < 3) await box.getByLabel('Powered return').selectOption(label);
        else await button(label).click();
        assert((await shown()).length > 0);
        for (const id of await shown()) {
          assert(!sections.has(id), 'Duplicate ' + id);
          sections.add(id);
        }
      }
      assert.deepEqual([...sections].sort(), parts.split(' ').sort());
      await button('Core').click();
      const core = await shown();
      assert.equal(core.length, 29);
      for (const label of ['2D', '3D', 'Colliders', 'Colliders']) {
        await button(label).click();
        assert.deepEqual(await shown(), core);
      }
      if (width === 390) {
        await button('Cubes').click();
        assert(+(await canvas.getAttribute('data-cells')) > 0);
        assert.deepEqual(await shown(), core);
        await button('Cubes').click();
      }
      await button('All tracks').click();
      assert.equal((await shown()).join(' '), parts);
      assert.equal(await canvas.getAttribute('data-framing'), 'all');
      await button('All tracks').click();
      assert.equal(await canvas.getAttribute('data-section'), 'all');
      await button('Bit').click();
      await viewTools(box, false);
      await button('Fit').click();
      assert.equal((await shown()).join(' '), parts);
      await viewTools(box);
      assert.equal(await button('All tracks').getAttribute('aria-pressed'), 'true');
      await viewTools(box, false);
      await box.getByLabel('Simulation speed').selectOption(layer === 'native' ? '64' : 'max');
      const inlet = box.locator('[data-field="inlet"]');
      const ports = await inlet.locator('option').evaluateAll((options) => options.map((o) => o.value));
      assert.deepEqual(ports, ['S', 'L']);
      assert(await inlet.isDisabled());
      assert.equal(await box.locator('[data-field="material"]').count(), 0);
      await button('Prepare').click();
      await p.waitForFunction(
        (sel) => document.querySelector(sel).dataset.result === 'waiting',
        selector,
        {timeout: 60000},
      );
      assert(await inlet.isEnabled());
      assert.equal(await button('Prepare').count(), 0);
      const tick = await box.getAttribute('data-time');
      assert.equal(await canvas.getAttribute('data-section'), 'all');
      assert.equal(await canvas.getAttribute('data-zoom'), '1');
      await box.locator('[data-ball=B]').click();
      assert(+(await canvas.getAttribute('data-zoom')) > 1);
      assert.equal((await shown()).join(' '), parts);
      await button('Fit').click();
      assert.equal(await canvas.getAttribute('data-zoom'), '1');
      assert.equal(await box.getAttribute('data-time'), tick);
      const initial = Number(await box.getAttribute('data-word'));
      for (const [index, op] of (layer === 'native'
        ? ['Branch', 'Blind', 'Blind', 'Branch']
        : width === 390
          ? ['Blind', 'Blind', 'Branch', 'Branch']
          : ['Branch', 'Branch']
      ).entries()) {
        console.log(width, layer, index, op);
        const port = op === 'Branch' ? 'S' : 'L';
        await inlet.selectOption(port);
        assert.equal(await box.getAttribute('data-drops'), String(index));
        await button('Run').click();
        await p.waitForFunction(
          ([sel, n]) => {
            const d = document.querySelector(sel).dataset;
            return d.result === 'fail' || Number(d.drops) === n;
          },
          [selector, index + 1],
          {timeout: 240000},
        );
        assert.equal(await box.getAttribute('data-result'), 'pass');
        assert.equal((await shown()).join(' '), parts);
        assert.equal(await canvas.getAttribute('data-zoom'), '1');
        assert.equal(await inlet.inputValue(), port);
        assert(await inlet.isEnabled());
        assert.equal(await box.getAttribute('data-crossing'), op === 'Branch' ? 'C' : 'B');
        const expected = initial ^ (index + 1) % 2;
        assert.equal(Number(await box.getAttribute('data-word')), expected);
        assert.equal(await box.getAttribute('data-out'), op === 'Branch' ? String(expected) : 'Lexit');
      }
      if (layer === 'physics' && width === 1440) {
        // On SSL the control exits and the resident returns, but both
        // took the control outlet. A terminal crossing cannot certify L.
        assert.equal(initial, 0);
        await inlet.selectOption('L');
        await button('Run').click();
        await p.waitForFunction(
          (sel) => {
            const {result, drops} = document.querySelector(sel).dataset;
            return result === 'fail' || drops === '3';
          },
          selector,
          {timeout: 180000},
        );
        assert.equal(await box.getAttribute('data-result'), 'fail');
        assert.equal(Number(await box.getAttribute('data-time')), 34298 / 960);
        assert.match(await box.locator('.simulation-status').innerText(), /B took the control outlet at X/);
        assert.match(await box.locator('pre').textContent(), /B  X\.control[\s\S]*C  C\.exit/);
        assert.equal(await box.getAttribute('data-out'), '');
        assert.equal(await box.getAttribute('data-drops'), '2');
        assert(await button('Run').isDisabled());
        assert(await inlet.isDisabled());

        // The revised wheel and collector retain B after SL. The original
        // escape is still exercised from its log in component-installations.
        await button('Reset').click();
        await button('Prepare').click({timeout: 60000});
        for (const port of ['S', 'L']) {
          await inlet.selectOption(port, {timeout: 60000});
          await button('Run').click({timeout: 60000});
        }
        await p.waitForFunction(
          (sel) => {
            const {result, drops} = document.querySelector(sel).dataset;
            return result === 'fail' || drops === '2';
          },
          selector,
          {timeout: 180000},
        );
        assert.equal(await box.getAttribute('data-result'), 'pass');
        assert.equal(Number(await box.getAttribute('data-time')), 75205 / 960);
        assert.match(await box.locator('.simulation-status').innerText(), /Exit Lexit · B held/);
        assert.equal(await box.getAttribute('data-word'), '0');
        assert.equal(await box.getAttribute('data-out'), 'Lexit');
        assert.equal(await box.getAttribute('data-drops'), '2');
        assert(await button('Run').isEnabled());
        assert(await inlet.isEnabled());
      }
      await p.screenshot({path: '/tmp/shared-' + layer + '-' + width + '.png'});
    }
    const scope = p.locator('#engineering');
    await setPanel(p, '#engineering');
    for (const label of ['3 × M-08 rocker', '1 × M-18 barrel', '3 × M-56 sorter', '5 × merge'])
      assert(await scope.getByRole('button', {name: label, exact: true}).isVisible());
    assert.match(await scope.innerText(), /20 actual semantic connections/);
    await p.locator('[data-layer=native]').click();
    await viewTools(p);
    await p.locator('#inspect-room').click();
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
