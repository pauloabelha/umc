import {moreAction, viewTools} from './browser-tools.mjs';
import {chromium} from 'playwright';
import assert from 'node:assert/strict';
const base = process.env.UMC_URL ?? 'http://127.0.0.1:5210';
const b = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const p = await b.newPage({viewport: {width, height: 900}, hasTouch: width === 390}),
      errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(base + '/research/vtech/lab/booklet/index.html?lesson=direct-loop');
    p.setDefaultTimeout(60000);
    for (const kind of ['loop', 'counter']) {
      await p.selectOption('#chapter-picker', 'direct-' + kind);
      for (const layer of ['native', 'physics']) {
        await p.locator('[data-layer=' + layer + ']').click();
        const selector = layer === 'native' ? '#transport' : '#physical-scope',
          host = p.locator(selector);
        const button = (name) => host.getByRole('button', {name, exact: true});
        const canvas = host.locator('canvas');
        const wait = (key, val) =>
          p.waitForFunction(
            ([s, key, val]) => document.querySelector(s).dataset[key] === val,
            [selector, key, val],
          );
        await wait('result', 'ready');
        const selectable = kind === 'loop' || layer === 'native';
        const choice = host.getByLabel('Type', {exact: true});
        assert.equal(await choice.isVisible(), selectable);
        if (selectable && width === 1440) {
          await choice.selectOption('C');
          await wait('material', 'C');
          await wait('result', 'ready');
        }
        await canvas.waitFor();
        assert(await canvas.isVisible());
        const owners = await canvas.getAttribute('data-owners');
        assert.equal(owners.split(' ').length, kind === 'counter' ? 44 : 59);
        if (kind === 'loop') {
          const ids = owners.split(' ');
          assert.deepEqual(
            ids.filter((id) => id.includes('lift')),
            ['lift'],
          );
          assert.equal(ids.filter((id) => id.startsWith('support-')).length, 38);
          assert(ids.includes('merge') && ids.includes('back') && ids.includes('A'));
        }
        await viewTools(host);
        await button('2D').click();
        await button('Cubes').click();
        assert(Number(await canvas.getAttribute('data-cells')) > 20);
        assert.equal(await canvas.getAttribute('data-owners'), owners);
        await button('Cubes').click();
        await button('3D').click();
        await viewTools(host, false);
        await p.waitForTimeout(200);
        const point = await canvas.evaluate((c) => {
          const temp = document.createElement('canvas'),
            g = temp.getContext('2d');
          temp.width = 120;
          temp.height = 90;
          g.drawImage(c, 0, 0, 120, 90);
          const data = g.getImageData(0, 0, 120, 90).data,
            pts = [];
          for (let i = 0; i < data.length; i += 4)
            if (Math.max(...data.slice(i, i + 3)) - Math.min(...data.slice(i, i + 3)) > 40)
              pts.push({
                x: ((((i / 4) % 120) + 0.5) * c.clientWidth) / 120,
                y: ((Math.floor(i / 480) + 0.5) * c.clientHeight) / 90,
              });
          return pts.length > 100 ? pts[Math.floor(pts.length * 0.4)] : null;
        });
        assert(point, 'Blank canvas');
        await canvas.click({position: point});
        assert(await canvas.getAttribute('data-focus'), 'Part was not focused');
        await viewTools(host);
        await button('Fit').click();
        await button('Follow').click();
        await viewTools(host, false);
        await button('Step').click();
        await wait('result', 'paused');
        if (selectable) assert(await choice.isDisabled());
        const before = Number(await host.getAttribute('data-time'));
        assert(before > 0);
        await host.getByLabel('Simulation speed').selectOption('32');
        if (width === 390 && kind === 'loop' && layer === 'native') {
          // Regress a mobile stall when the first RAF timestamp preceded
          // the click. Later frames run on the real browser clock.
          await button('Resume').evaluate((button) => {
            const original = window.requestAnimationFrame;
            const earlier = performance.now() - 5;
            window.requestAnimationFrame = (fn) => original.call(window, () => fn(earlier));
            try {
              button.click();
            } finally {
              window.requestAnimationFrame = original;
            }
          });
        } else await button('Resume').click();
        await p.waitForFunction(
          (s) =>
            +document.querySelector(s).dataset.laps >= 2 ||
            document.querySelector(s).dataset.result === 'fail',
          selector,
        );
        assert.notEqual(await host.getAttribute('data-result'), 'fail', await host.innerText());
        await button('Pause').click();
        const stopped = await host.getAttribute('data-time');
        await p.waitForTimeout(120);
        assert.equal(await host.getAttribute('data-time'), stopped);
        const words = (await host.getAttribute('data-completed')).split(',');
        for (let i = 1; i < words.length; i++)
          assert.equal(
            parseInt(words[i], 2),
            (parseInt(words[i - 1], 2) + 1) % (kind === 'loop' ? 2 : 4),
          );
        assert(words.length >= 2);
        await moreAction(host, '[data-action=cut]:text-is("Disconnect")');
        await wait('result', 'ready');
        await button('Run').click();
        await wait('result', 'fail');
        assert.equal(await host.getAttribute('data-laps'), '0');
        assert(await button('Run').isDisabled());
        assert(await button('Step').isDisabled());
        await moreAction(host, '[data-action=cut]:text-is("Reconnect")');
        await wait('result', 'ready');
        await button('Reset').click();
        await wait('result', 'ready');
        if (selectable) {
          assert(await choice.isEnabled());
          assert.equal(await choice.inputValue(), width === 1440 ? 'C' : 'B');
        }
        assert(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
        console.log(width, kind, layer, words, stopped, 'cut failed as expected');
      }
    }
    assert.deepEqual(errors, []);
    await p.close();
  }
} finally {
  await b.close();
}
