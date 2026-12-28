import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {viewTools, setPanel} from './browser-tools.mjs';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:4173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});

try {
  for (const [width, initial] of [
    [390, 0],
    [1440, 1],
  ]) {
    const page = await browser.newPage({viewport: {width, height: 900}, hasTouch: width === 390});
    page.setDefaultTimeout(60000);
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.goto(base + '/research/vtech/lab/booklet/index.html?lesson=direct-shared&returns=shared');
    const chooser = page.locator('#room-layout');
    assert.equal(await chooser.inputValue(), 'shared');
    if (initial) await page.getByRole('button', {name: /Toggle input bit D/}).click();
    await setPanel(page, '#component-book');
    const contract = page.locator('#component-contract');
    await contract.locator('[data-child=merge0-out]').waitFor();
    for (const id of ['merge0', 'merge1'])
      assert.match(await contract.locator('[data-child=' + id + ']').innerText(), /Passive Y/);
    await contract.locator('[data-child=merge1-out]').click();
    await contract.locator('[data-child=S-lift5]').click();
    assert.match(await contract.innerText(), /\+3 levels/);
    await setPanel(page, '#component-book', false);
    await setPanel(page, '#engineering');
    assert.match(await page.locator('#model-scope').innerText(), /2 custom Y guides/);
    assert.match(await page.locator('#model-scope').innerText(), /3 × merge/);
    await setPanel(page, '#engineering', false);
    let installed;
    for (const [layer, selector] of [
      ['native', '#transport'],
      ['physics', '#physical-scope'],
    ]) {
      await page.locator('[data-layer=' + layer + ']').click();
      const host = page.locator(selector);
      const canvas = host.locator('canvas[data-owners]');
      await canvas.waitFor();
      const owners = (await canvas.getAttribute('data-owners')).split(' ');
      const shown = async () => (await canvas.getAttribute('data-shown')).split(' ');
      const click = (name) => host.getByRole('button', {name, exact: true}).click();
      const {ink, margin} = await canvas.evaluate((c) => {
        const g = document.createElement('canvas').getContext('2d');
        const w = (g.canvas.width = c.width),
          h = (g.canvas.height = c.height);
        g.drawImage(c, 0, 0);
        const data = g.getImageData(0, 0, w, h).data;
        let ink = 0,
          margin = Infinity;
        for (let i = 0; i < data.length; i += 4) {
          const r = data[i],
            g = data[i + 1],
            b = data[i + 2];
          if (Math.max(r, g, b) - Math.min(r, g, b) < 40) continue;
          const x = (i / 4) % w,
            y = Math.floor(i / 4 / w);
          margin = Math.min(margin, x, y, w - 1 - x, h - 1 - y);
          ink++;
        }
        return {ink, margin};
      });
      assert(ink > 1000 && margin > 5, JSON.stringify({ink, margin}));
      assert.equal(owners.length, 45);
      assert.equal(new Set(owners).size, 45);
      if (installed) assert.deepEqual(owners, installed);
      installed = owners;
      assert.deepEqual(await shown(), owners);
      assert.equal(await host.getAttribute('data-layout'), 'shared');
      assert.equal(await host.getAttribute('data-word'), String(initial));
      await viewTools(host);
      const visible = [];
      for (const label of ['Bit', 'Barrel', 'Merges']) {
        await click(label);
        visible.push(...(await shown()));
      }
      for (const [key, n] of [
        ['merge0', 3],
        ['merge1', 5],
      ]) {
        await host.getByLabel('Powered return').selectOption(key);
        const parts = await shown();
        assert(parts.includes(key));
        assert.equal(parts.filter((p) => p.includes('-lift')).length, n);
        visible.push(...parts);
      }
      assert.deepEqual(visible.sort(), [...owners].sort());
      await click('All tracks');
      await viewTools(host, false);
      assert.deepEqual(await shown(), owners);
      await host.getByLabel('Simulation speed').selectOption(layer === 'native' ? '64' : 'max');
      await click('Prepare');
      await page.waitForFunction(
        (sel) => document.querySelector(sel).dataset.result === 'waiting',
        selector,
      );
      for (const [i, port] of [...'LLSS'].entries()) {
        await host.locator('[data-field=inlet]').selectOption(port);
        await click('Run');
        await page.waitForFunction(
          ([sel, n]) => {
            const {result, drops} = document.querySelector(sel).dataset;
            return result === 'fail' || +drops === n;
          },
          [selector, i + 1],
          {timeout: 180000},
        );
        const word = String(initial ^ (i + 1) % 2);
        assert.equal(
          await host.getAttribute('data-result'),
          'pass',
          await host.locator('output').innerText(),
        );
        assert.equal(await host.getAttribute('data-word'), word);
        assert.equal(await host.getAttribute('data-out'), port === 'L' ? 'Lexit' : word);
        if (port === 'L') {
          const events = await host.locator('.bench-links pre').textContent();
          assert.match(events, /C  merge0\.out/);
          assert.match(events, /B  merge1\.out/);
          assert.match(events, /B  merge0\.out/);
        }
      }
      assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
      console.log(
        width,
        layer,
        'PASS 8 wheels, 45 installed parts, D=' + initial,
        'LLSS',
        await host.getAttribute('data-time'),
      );
    }
    if (!initial) {
      const host = page.locator('#physical-scope');
      const click = (name) => host.getByRole('button', {name, exact: true}).click();
      await click('Reset');
      await host.getByLabel('Simulation speed').selectOption('max');
      await click('Prepare');
      await page.locator('#physical-scope[data-result=waiting]').waitFor();
      for (const [i, port] of [...'SSLL'].entries()) {
        await host.locator('[data-field=inlet]').selectOption(port);
        await click('Run');
        const count = i + 1;
        await page
          .locator('#physical-scope[data-result=pass][data-drops="' + count + '"]')
          .waitFor({timeout: 180000});
      }
      assert.equal(await host.getAttribute('data-out'), 'Lexit');
      assert.equal(await host.getAttribute('data-word'), '0');
      const events = await host.locator('.bench-links pre').textContent();
      assert.doesNotMatch(events, /B  X\.control/);
      assert.match(events, /B  X\.helper/);
      console.log(width, 'physics retains the resident after SSLL from 0');
    }
    await chooser.selectOption('compact');
    await page.locator('#physical-scope[data-layout=compact] canvas').waitFor();
    assert.deepEqual(errors, []);
    await page.close();
  }
} finally {
  await browser.close();
}
