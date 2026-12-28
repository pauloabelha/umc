import {moreAction, overview, setPanel, viewTools} from './browser-tools.mjs';
import {buildBoard} from './connected/board.mjs';
import {chromium} from 'playwright';
import assert from 'node:assert/strict';
// Recheck one width and start with: node test-decjz-browser.mjs 390 0
const cases =
  process.argv.length > 2
    ? [process.argv.slice(2).map(Number)]
    : [
        [390, 0],
        [1440, 3],
      ];
for (const [width, word] of cases) assert([390, 1440].includes(width) && [0, 1, 2, 3].includes(word));
const model = await buildBoard(3, {semantic: true});
const leaves = (node) => (node.children.length ? node.children.flatMap(leaves) : [node.id]);
const expected = leaves(model.component).sort();
model.dispose();
const b = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const [width, initial] of cases) {
    const p = await b.newPage({viewport: {width, height: 900}, hasTouch: width === 390}),
      errors = [];
    p.setDefaultTimeout(60000);
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(
      (process.env.UMC_URL ?? 'http://127.0.0.1:5210') +
        '/research/vtech/lab/booklet/index.html?lesson=direct-decjz&layer=umc',
    );
    // Start at 3, then repeatedly admit new marbles without changing the input.
    await p.locator('[data-input-bit="0:0"]').click();
    await p.locator('[data-input-bit="0:1"]').click();
    for (let step = 0; step < 5; step++) {
      if (step > 0) await p.locator('#cross').click();
      if (!(await p.evaluate(() => window.__booklet.run.done))) {
        await moreAction(p, '#finish');
        await p.waitForFunction(() => window.__booklet.run.done);
      }
      const s = await p.evaluate(() => ({
        state: window.__booklet.run.observed.data,
        exit: window.__booklet.run.net.cursor,
        calls: window.__booklet.run.net.calls,
        debt: window.__booklet.run.net.debt,
        laps: window.__booklet.run.laps,
      }));
      assert.equal(s.state, Math.max(0, 2 - step));
      assert.equal(s.exit, step > 2 ? -3 : -2);
      assert.equal(s.laps, step + 1);
      assert.equal(s.calls, [1, 3, 4, 8, 12][step]);
    }
    assert.match(await p.locator('#status').innerText(), /ZERO/);
    for (let bit = 0; bit < 2; bit++)
      if (!(initial & (1 << bit))) await p.locator('[data-input-bit="0:' + bit + '"]').click();
    const toggle = (name) => p.locator('[data-layer=' + name + ']').click();
    for (const [layer, selector] of [
      ['native', '#transport'],
      ['physics', '#physical-scope'],
    ]) {
      await toggle(layer);
      const host = p.locator(selector);
      const canvas = host.locator('canvas[data-owners]');
      const click = (name) => host.getByRole('button', {name, exact: true}).click();
      const state = () => host.evaluate((el) => ({...el.dataset}));
      await canvas.waitFor();
      assert.equal(await p.locator('[data-surface]:visible').count(), 1);
      assert.equal(+(await state()).word, initial);
      const owners = (await canvas.getAttribute('data-owners')).split(' ');
      assert.deepEqual(owners.sort(), expected);
      const {position, pixels, margin} = await overview(canvas, expected.length);
      if (width === 390) await canvas.tap({position});
      else await canvas.click({position});
      assert(owners.includes(await canvas.getAttribute('data-focus')));
      await click('Fit');
      await viewTools(host);
      const shown = async () => (await canvas.getAttribute('data-shown')).split(' ');
      if (width === 390) {
        const seen = [];
        for (const room of ['R0', 'R1']) {
          await click(room);
          const ids = await shown();
          assert(ids.includes(room + '/D') && ids.includes(room + '/B/tray'));
          assert(ids.every((part) => part.startsWith(room + '/')));
          seen.push(...ids);
        }
        const routes = host.getByLabel('Board route');
        for (const key of await routes
          .locator('option')
          .evaluateAll((os) => os.map((o) => o.value).filter(Boolean))) {
          await routes.selectOption(key);
          seen.push(...(await shown()));
        }
        assert.deepEqual(seen.sort(), expected);
        await click('All tracks');
      }
      for (const mode of layer === 'physics' ? ['2D', '3D', 'Colliders', 'Colliders'] : ['2D', '3D']) {
        await click(mode);
        assert.deepEqual((await shown()).sort(), expected);
      }
      if (width === 390 && layer === 'physics') {
        await click('Cubes');
        assert(+(await canvas.getAttribute('data-cells')) > 0);
        assert.deepEqual((await shown()).sort(), expected);
        await click('Cubes');
      }
      await viewTools(host, false);
      console.log(width, layer, 'framed', owners.length, 'parts', {pixels, margin});
      const speed = host.getByLabel('Simulation speed');
      await speed.selectOption('0.25');
      await click('Prepare');
      await click('Pause');
      await host.locator('[data-action=step]:enabled').waitFor();
      const before = +(await state()).time;
      await click('Step');
      await p.waitForFunction(
        ([sel, old]) => +document.querySelector(sel).dataset.time > old,
        [selector, before],
      );
      assert(Math.abs(+(await state()).time - before - (layer === 'native' ? 1 : 1 / 960)) < 1e-8);
      await speed.selectOption('max');
      await click('Resume');
      await p.waitForFunction(
        (sel) => ['waiting', 'fail'].includes(document.querySelector(sel).dataset.result),
        selector,
      );
      assert.equal((await state()).result, 'waiting', await host.locator('output').innerText());
      const residents = async () =>
        host
          .locator('.mechanism-halo:not([hidden])')
          .evaluateAll((nodes) => nodes.map((el) => el.dataset.token).sort());
      const helpers = ['helper@R0', 'helper@R1'];
      assert.deepEqual(await residents(), helpers);
      for (const key of helpers) {
        await host.locator('[data-ball="' + key + '"]').click();
        assert(+(await canvas.getAttribute('data-zoom')) > 1);
        await click('Fit');
      }
      const requests = layer === 'native' ? 5 : 2;
      for (let i = 0; i < requests; i++) {
        const prior = await state();
        await click('Run');
        await p.waitForFunction(
          ([sel, n]) => {
            const d = document.querySelector(sel).dataset;
            return d.result === 'fail' || +d.drops === n;
          },
          [selector, i + 1],
          {timeout: 480000},
        );
        const after = await state();
        assert.equal(after.result, 'pass', await host.locator('output').innerText());
        assert.equal(after.out, i < initial ? 'decremented' : 'zero');
        assert.equal(after.observedExit, after.out);
        assert.equal(after.ready, 'true');
        assert.equal(+after.word, Math.max(0, initial - 1 - i));
        assert(+after.time > +prior.time);
        assert.deepEqual(await residents(), helpers);
        assert.match(
          await host.locator('.bench-links pre').textContent(),
          new RegExp('control@' + (i + 1) + ' '),
        );
        assert(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
        console.log(width, layer, i + 1, after.out, after.word, after.time, {pixels, margin});
      }
      await click('Reset');
      await canvas.waitFor();
      assert.equal((await state()).drops, '0');
      assert.equal(+(await state()).word, initial);
      assert.deepEqual(await residents(), []);
    }
    await setPanel(p, '#component-book');
    const structure = p.locator('#component-contract');
    await structure.locator('[data-child=R1]').click();
    await structure.locator('[data-child="R1/D"]').waitFor();
    await setPanel(p, '#component-book', false);
    await setPanel(p, '#engineering');
    const inventory = p.locator('#model-scope');
    for (const label of ['6 × M-08 rocker', '2 × M-18 barrel', '6 × M-56 sorter', '6 × merge'])
      assert(await inventory.getByRole('button', {name: label, exact: true}).isVisible());
    await inventory.getByRole('button', {name: '2 × shared bit'}).click();
    await p.locator('#physical-scope canvas[data-section=all]').waitFor();
    assert.equal(await p.inputValue('#chapter-picker'), 'direct-shared');
    assert.equal(await p.locator('body').getAttribute('data-execution-layer'), 'physics');
    assert.equal(await p.locator('[data-surface]:visible').count(), 1);
    assert.deepEqual(errors, []);
    await p.close();
    console.log(width, 'PASS repeated DECJZ across three layers and both installed room instances');
  }
} finally {
  await b.close();
}
