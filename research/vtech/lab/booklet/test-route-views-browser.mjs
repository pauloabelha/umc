import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {viewTools} from './browser-tools.mjs';

// Check the rendered image as well as membership. A complete scene graph
// can still have clipped geometry or an empty canvas.
async function overview(canvas, count) {
  const owners = await canvas.getAttribute('data-owners');
  assert.equal(owners.split(' ').length, count);
  assert.equal(await canvas.getAttribute('data-shown'), owners);
  assert.equal(await canvas.getAttribute('data-section'), 'all');
  assert.equal(await canvas.getAttribute('data-zoom'), '1');
  const {pixels, margin, position} = await canvas.evaluate((c) => {
    const g = document.createElement('canvas').getContext('2d');
    const w = (g.canvas.width = c.width),
      h = (g.canvas.height = c.height);
    g.drawImage(c, 0, 0);
    const a = g.getImageData(0, 0, w, h).data;
    let pixels = 0,
      margin = Infinity,
      nearest = Infinity,
      position;
    for (let i = 0; i < a.length; i += 4) {
      const r = a[i],
        green = a[i + 1],
        b = a[i + 2];
      if (Math.max(r, green, b) - Math.min(r, green, b) < 40) continue;
      const x = (i / 4) % w,
        y = Math.floor(i / 4 / w);
      margin = Math.min(margin, x, y, w - 1 - x, h - 1 - y);
      // Pick a painted part near the centre without assuming a particular layout.
      const distance = (x - w / 2) ** 2 + (y - h / 2) ** 2;
      if (distance < nearest && Math.max(r, green, b) - Math.min(r, green, b) > 100) {
        nearest = distance;
        position = {x: ((x + 0.5) * c.clientWidth) / w, y: ((y + 0.5) * c.clientHeight) / h};
      }
      pixels++;
    }
    return {pixels, margin, position};
  });
  assert(position && pixels > 1000 && margin > 5, JSON.stringify({pixels, margin}));
  return {pixels, margin, position};
}

// Release the stationary finger last. It must not become a pick.
async function pinch(p, c) {
  await c.scrollIntoViewIfNeeded();
  const box = await c.boundingBox();
  const client = await p.context().newCDPSession(p);
  const touch = (type, ...offsets) =>
    client.send('Input.dispatchTouchEvent', {
      type,
      touchPoints: offsets.map((offset, id) => ({
        x: box.x + box.width / 2 + offset,
        y: box.y + box.height / 2,
        id,
      })),
    });
  await touch('touchStart', 0, 45);
  await touch('touchMove', 0, 90);
  await touch('touchEnd');
  await client.detach();
  assert(+(await c.getAttribute('data-zoom')) > 1);
  assert(!(await c.getAttribute('data-focus')));
}

const base = process.env.UMC_URL ?? 'http://127.0.0.1:4173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const p = await browser.newPage({viewport: {width, height: 900}, hasTouch: width === 390});
    p.setDefaultTimeout(60000);
    const errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    const click = (parent, name) => parent.getByRole('button', {name, exact: true}).click();
    const layer = (name) => p.locator('[data-layer=' + name + ']').click();
    const fits = async () =>
      assert(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
    await p.goto(base + '/research/vtech/lab/booklet/index.html?lesson=direct-shared&returns=reference');
    await p.getByRole('button', {name: /Toggle input bit D/}).waitFor();
    await layer('umc');
    const diagram = p.locator('#direct-diagram');
    await diagram.locator('[data-diagram-bit]').waitFor();
    const bit = diagram.locator('[data-diagram-bit]');
    await bit.press('Enter');
    await p.locator('#value').filter({hasText: /^1$/}).waitFor();
    assert.deepEqual(
      await diagram.locator('[data-next]').evaluateAll((ports) => ports.map((p) => +p.dataset.next)),
      [1, 1, 0],
    );
    for (const [label, out] of [
      ['Branch', 0],
      ['Blind', 2],
      ['Blind', 2],
      ['Branch', 1],
    ]) {
      const calls = await p.evaluate(() => window.__booklet.run.net.calls);
      await p.locator('#lower-controls [data-field=inlet]').selectOption(label === 'Branch' ? 'S' : 'L');
      await click(p.locator('#lower-controls'), 'Run');
      await p.waitForFunction(
        (n) => window.__booklet.run.net.calls === n + 1 && !window.__booklet.queued,
        calls,
      );
      assert.equal(await diagram.locator('[data-active=true]').getAttribute('data-out'), String(out));
    }
    await fits();
    const chooser = p.locator('#room-layout');
    assert.equal(await chooser.inputValue(), 'reference');
    for (const [layout, count] of [
      ['reference', 167],
      ['compact', 83],
    ]) {
      if (layout === 'compact') await chooser.selectOption(layout);
      for (const [name, sel] of [
        ['native', '#transport'],
        ['physics', '#physical-scope'],
      ]) {
        await layer(name);
        const host = p.locator(sel);
        const c = host.locator('canvas[data-zoom]');
        await c.waitFor();
        assert.equal(await host.getAttribute('data-layout'), layout);
        const {position, pixels, margin} = await overview(c, count);
        if (width === 390) await c.tap({position});
        else await c.click({position});
        const focus = await c.getAttribute('data-focus');
        assert(focus && +(await c.getAttribute('data-zoom')) > 1);
        await click(host, 'Fit');
        assert(!(await c.getAttribute('data-focus')));
        console.log(width, layout, name, {count, pixels, margin, focus});
        await click(host, 'Zoom in');
        assert(+(await c.getAttribute('data-zoom')) > 1);
        await click(host, 'Zoom out');
        assert.equal(await c.getAttribute('data-zoom'), '1');
        if (width === 390 && name === 'native') await pinch(p, c);
        await click(host, 'Fit');
        await overview(c, count);
        assert.equal(await host.getAttribute('data-drops'), '0');
        assert.equal(await host.getAttribute('data-word'), '1');
        if (layout === 'compact') {
          await host.getByLabel('Simulation speed').selectOption('0.25');
          await viewTools(host);
          await click(host, 'Bit');
          await viewTools(host, false);
          await click(host, 'Zoom in');
          const zoom = await c.getAttribute('data-zoom');
          await click(host, 'Prepare');
          await click(host, 'Pause');
          await host.locator('button:enabled').filter({hasText: 'Step'}).waitFor();
          const time = () => host.getAttribute('data-time').then(Number);
          const before = await time();
          await click(host, 'Step');
          await p.waitForFunction(
            ([selector, old]) => +document.querySelector(selector).dataset.time > old,
            [sel, before],
          );
          assert(Math.abs((await time()) - before - (name === 'native' ? 1 : 1 / 960)) < 1e-8);
          assert.equal(await c.getAttribute('data-section'), 'memory');
          assert.equal(await c.getAttribute('data-zoom'), zoom);
          await click(host, 'Reset');
          await c.waitFor();
          assert.equal(await time(), 0);
          await overview(c, count);
        }
        await fits();
      }
    }
    await p.selectOption('#chapter-picker', 'magnetic');
    const host = p.locator('#mechanism-physical-view');
    await layer('physics');
    await host.locator('canvas').waitFor();
    const paths = host.locator('.observed-paths');
    assert.equal(await paths.locator('polyline').count(), 0);
    for (const m of ['B', 'C']) {
      await host.locator('[data-field=material]').selectOption(m);
      await click(host, 'Run');
      await host
        .locator('output')
        .filter({hasText: m + ' →'})
        .waitFor();
      const trace = paths.locator('[data-material=' + m + ']');
      const data = await trace.getAttribute('points');
      assert(data.split(' ').length > 8 && !/NaN/.test(data));
    }
    const tick = await host.getAttribute('data-tick');
    const before = await paths.locator('polyline').first().getAttribute('points');
    await viewTools(host);
    await click(host, '2D');
    assert.notEqual(await paths.locator('polyline').first().getAttribute('points'), before);
    await click(host, 'Paths');
    await viewTools(host, false);
    assert(await paths.isHidden());
    assert.equal(await host.getAttribute('data-tick'), tick);
    await layer('native');
    assert(await p.locator('#mechanism-diagram .observed-paths').isHidden());
    await layer('physics');
    await click(host, 'Reset');
    await host.locator('canvas').waitFor();
    assert.equal(await paths.locator('polyline').count(), 0);
    await fits();
    assert.deepEqual(errors, []);
    await p.close();
    console.log(
      width,
      'PASS whole installations, zoom, preserved cutaways, shared UMC drops, M-56 paths and reset',
    );
  }
} finally {
  await browser.close();
}
