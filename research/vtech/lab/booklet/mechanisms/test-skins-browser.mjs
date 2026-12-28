import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {viewTools} from '../browser-tools.mjs';

// Look at the delivered canvas, including when the selected view is
// switched underneath a retained marble. No renderer or solver bindings.
const base = process.env.UMC_URL ?? 'http://127.0.0.1:4173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
async function sample(canvas, appearance) {
  assert.equal(await canvas.getAttribute('data-appearance'), appearance);
  const pixels = await canvas.evaluate((element) => {
    const thumb = document.createElement('canvas');
    thumb.width = 120;
    thumb.height = 70;
    const ctx = thumb.getContext('2d');
    ctx.drawImage(element, 0, 0, thumb.width, thumb.height);
    const data = ctx.getImageData(0, 0, thumb.width, thumb.height).data;
    let color = 0;
    for (let i = 0; i < data.length; i += 4)
      if (Math.max(...data.slice(i, i + 3)) - Math.min(...data.slice(i, i + 3)) > 35) color++;
    return {color, image: thumb.toDataURL()};
  });
  assert(pixels.color > 30, 'Empty ' + appearance + ' view');
  return pixels.image;
}
try {
  for (const width of [390, 1440]) {
    const p = await browser.newPage({viewport: {width, height: 920}, hasTouch: width === 390});
    const errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(base + '/research/vtech/lab/booklet/index.html?mechanism=merge');
    for (const name of ['merge', 'barrel', 'magnetic']) {
      await p.selectOption('#chapter-picker', name);
      let identity;
      for (const selector of ['#mechanism-diagram', '#mechanism-physical-view']) {
        await p.locator(selector === '#mechanism-physical-view' ? '[data-layer=physics]' : '[data-layer=native]').click();
        const host = p.locator(selector);
        const click = (label) => host.getByRole('button', {name: label, exact: true}).click();
        const wait = (result) =>
          p.waitForFunction(
            ([id, r]) => document.querySelector(id)?.dataset.result === r,
            [selector, result],
          );
        await wait('ready');
        const canvas = host.locator('canvas');
        await canvas.waitFor();
        const owners = await canvas.getAttribute('data-owners');
        assert.equal(
          owners,
          await host.locator('[data-part]').evaluateAll((bs) => bs.map((b) => b.dataset.part).join(' ')),
        );
        const skin = await sample(canvas, 'parts');
        if (identity) assert(identity === skin, 'Different initial assembly');
        identity = skin;
        await viewTools(host);
        await click('Colliders');
        const raw = await sample(canvas, 'colliders');
        assert(skin !== raw, 'Missing display shell');
        await click('Cubes');
        assert.equal(await canvas.getAttribute('data-owners'), owners);
        const cubes = await sample(canvas, 'cubes');
        assert(cubes !== raw && cubes !== skin);
        await click('Cubes');
        assert(skin === (await sample(canvas, 'parts')), 'Switching changed the assembly');
        if (name === 'magnetic') {
          await host.locator('[data-part="X/strip"]').click();
          assert.equal(await canvas.getAttribute('data-focus'), 'X/strip');
          assert.notEqual(await sample(canvas, 'parts'), skin);
          await click('Fit');
          await host.getByRole('combobox', {name: 'Simulation speed'}).selectOption('4');
          await click('Follow');
          await viewTools(host, false);
          const physical = selector === '#mechanism-physical-view';
          for (const [i, marble] of [...'BCCB'].entries()) {
            const branch = marble === 'B' ? ['helper', 'near'] : ['control', 'far'];
            await host.locator('[data-field=material]').selectOption(marble);
            await click('Run');
            await wait('pass');
            assert.equal(await host.getAttribute('data-drops'), String(i + 1));
            const result = await host.locator('output').innerText();
            assert.ok(result.startsWith(marble + ' → ' + branch[Number(physical)]), result);
          }
          await viewTools(host);
          await click('Follow');
          await click('Fit');
          assert.equal(await canvas.getAttribute('data-owners'), owners);
        }
        if (name === 'barrel') {
          await host.getByRole('combobox', {name: 'Simulation speed'}).selectOption('4');
          const material = host.locator('[data-field=material]');
          await material.selectOption('C');
          await click('Run');
          await wait('waiting');
          const tick = await host.getAttribute('data-tick');
          const held = await sample(canvas, 'parts');
          await click('Colliders');
          await click('Colliders');
          assert(held === (await sample(canvas, 'parts')));
          assert.equal(await host.getAttribute('data-tick'), tick);
          assert.equal(await material.inputValue(), 'B');
          await click('Run');
          await wait('pass');
          assert.equal(await host.getAttribute('data-pairs'), '1');
        }
        await viewTools(host, false);
        assert.deepEqual(errors, []);
        console.log(width, name, selector, 'parts, colliders, cubes, retained state PASS');
      }
    }
    await p.close();
  }
} finally {
  await browser.close();
}
