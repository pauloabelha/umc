import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {library} from '../../../../vite.config.js';
import {readFileSync} from 'node:fs';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:5173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const width of [390, 1440]) {
    const p = await browser.newPage({viewport: {width, height: 900}, hasTouch: width === 390});
    const errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(base + '/');
    await p.locator('#physical-scope canvas').waitFor();
    const chapters = await p
      .locator('#chapter-picker option')
      .evaluateAll((os) => os.map((x) => x.value));
    assert.equal(new Set(chapters).size, 26);
    if (width === 390) {
      const files = await p
        .locator('.library a[href^="/book/"]')
        .evaluateAll((as) => as.map((a) => a.pathname));
      assert.equal(files.length, 5);
      for (const path of files) {
        const response = await p.request.get(base + path);
        assert(response.ok(), path);
        const bytes = await response.body();
        assert.equal(bytes.subarray(0, 5).toString(), '%PDF-');
        assert(
          readFileSync(new URL('../../../../' + library[path.split('/').pop()], import.meta.url)).equals(
            bytes,
          ),
        );
      }
    }
    const select = (id) => p.selectOption('#chapter-picker', id);
    const layer = (name) => p.locator('[data-layer=' + name + ']').click();
    const finish = async () => {
      await p.locator('#finish').click();
      await p.waitForFunction(() => window.__booklet.run.done && !window.__booklet.queued);
      assert.match(await p.locator('#status').innerText(), /^PASS/);
    };
    for (const id of chapters) {
      await select(id);
      await p.locator('#component-book summary').first().click();
      await p.locator('#component-contract dl').first().waitFor();
      if (id === 'direct-bit') {
        assert.match(await p.locator('#component-contract').innerText(), /4 × 3 × 3/);
        await p.getByText('Try a support stack').click();
        await p.getByLabel('Raise Bit').selectOption('3');
        assert.equal(await p.locator('.support-plan i').count(), 6);
        await p.getByLabel('Support cube').selectOption('B-02');
        assert.equal(await p.locator('.support-plan i[title^="B-02"]').count(), 6);
      }
      if (id === 'direct-shared') {
        assert.equal(await p.locator('#room-layout').inputValue(), 'reference');
        await p.locator('[data-child=C-return]').click();
        await p.locator('[data-child=C-lift1]').click();
        assert.match(await p.locator('#component-contract').innerText(), /rise is 60 mm/);
        await p.selectOption('#room-layout', 'compact');
        await p.locator('#component-book summary').first().click();
        await p.locator('#component-contract button').filter({hasText: 'C-return'}).click();
        await p.locator('#component-contract button').filter({hasText: 'C-lift1 ·'}).first().click();
        assert.match(await p.locator('#component-contract').innerText(), /\+3 levels/);
      }
      await p.locator('#component-book summary').first().click();
      if (id === 'simple-loop') {
        for (const key of ['native', 'physics']) {
          await layer(key);
          const box = p.locator(key === 'native' ? '#transport' : '#physical-scope');
          await box.locator('canvas').waitFor();
          await box.getByRole('button', {name: 'Step', exact: true}).click();
          assert.equal(await box.getAttribute('data-result'), 'paused');
          await box.getByRole('button', {name: 'Reset', exact: true}).click();
          const start = () => box.getByRole('button', {name: 'Drop marble'}).click();
          await box.getByLabel('Simulation speed').selectOption('32');
          await start();
          await box.locator('canvas').first().waitFor();
          await p.waitForFunction((el) => Number(el.dataset.laps) >= 2, await box.elementHandle());
          await box.getByRole('button', {name: 'Pause', exact: true}).click();
          assert.equal(await box.getAttribute('data-result'), 'paused');
          await box.getByRole('button', {name: 'Cut return'}).click();
          await start();
          await p.waitForFunction((el) => el.dataset.result === 'fail', await box.elementHandle());
          assert.equal(await box.getAttribute('data-laps'), '0');
        }
      } else if (['merge', 'barrel', 'magnetic'].includes(id)) {
        await p.locator('#mechanism-diagram canvas').waitFor();
      } else {
        const direct = id.startsWith('direct-');
        assert.equal(await p.locator('[data-layer=source]').isHidden(), direct);
        assert.equal(await p.locator('[data-layer=isa]').isHidden(), direct);
        assert((await p.locator('[data-input-bit]').count()) > 0);
        if (!direct) {
          for (const upper of ['source', 'isa']) {
            await layer(upper);
            if (id === 'loop') {
              await p.selectOption('#upper-speed', '2');
              await p.locator('#upper-play').click();
              await p.waitForFunction(() => document.querySelectorAll('#upper-log li').length > 1);
              await p.locator('#upper-play').click();
              assert.equal(await p.locator('#upper-play').innerText(), 'Play');
              await p.locator('#upper-reset').click();
              assert.equal(await p.locator('#upper-log li').count(), 1);
            }
            await p.locator('#upper-step').click();
            if (await p.locator('#upper-run').isEnabled()) await p.locator('#upper-run').click();
            assert((await p.locator('#upper-log li').count()) > 1);
          }
        }
        await layer('umc');
        await p.locator('#cross').click();
        assert.equal(await p.evaluate(() => window.__booklet.run.net.calls), 1);
        await layer('native');
        const room = await p.evaluate(() => window.__booklet.run.net.kind !== 'ordinary-rockers');
        if (id === 'direct-shared') await p.locator('#transport canvas').waitFor();
        else if (room) {
          await p.locator('#room3d').waitFor();
          await p.locator('#net').waitFor();
        } else await p.locator('#circuit-window canvas:visible').first().waitFor();
        await layer('physics');
        if (room && id !== 'direct-shared')
          assert.match(await p.locator('#physical-scope').innerText(), /open|No connected/);
        else await p.locator('#physical-scope canvas').waitFor();
        if (['direct-problem', 'direct-fixed-counter', 'direct-bidirectional', 'not'].includes(id)) {
          await layer('umc');
          await finish();
          const calls = await p.evaluate(() => window.__booklet.run.net.calls);
          const req = p.locator('#requests button').first();
          await p.selectOption('#speed', '240');
          if (await req.count()) await req.click();
          else await p.locator('#again').click();
          await p.waitForFunction(
            (prev) =>
              window.__booklet.run.net.calls > prev &&
              window.__booklet.run.done &&
              !window.__booklet.queued,
            calls,
          );
          if (id === 'direct-problem')
            assert.equal(await p.evaluate(() => window.__booklet.run.observed.data), 2);
          if (id === 'not') {
            assert.equal(await p.locator('#value').innerText(), '0');
            await layer('source');
            assert.match(await p.locator('#upper-progress').innerText(), /retained/);
          }
        }
      }
      assert(
        await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1),
        id + ' overflow',
      );
      assert.deepEqual(errors, [], id);
      console.log(width, id, 'PASS');
    }
    await p.close();
  }
} finally {
  await browser.close();
}
