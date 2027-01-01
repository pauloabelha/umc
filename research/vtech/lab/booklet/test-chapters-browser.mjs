import {moreAction, viewTools} from './browser-tools.mjs';
import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {library} from '../../../../vite.config.js';
import {readFileSync} from 'node:fs';
import {rfById} from './rf-reader.mjs';
import chapterPages from './chapters.json' with {type: 'json'};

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
    assert.equal(new Set(chapters).size, 29);
    assert.deepEqual(chapters.slice(0, 5), [
      'direct-loop', 'direct-bit', 'merge', 'simple-loop', 'direct-counter',
    ]);
    assert.equal(await p.inputValue('#chapter-picker'), 'direct-loop');
    assert(await p.locator('#prev-lesson').isDisabled());
    const model = await p.locator('#physical-scope canvas').boundingBox();
    const schematic = await p.locator('#loop-wiring svg').boundingBox();
    assert(width === 390
      ? model.y + model.height <= schematic.y
      : model.x + model.width <= schematic.x);
    const visits = () => p.locator('#loop-observation tbody tr')
      .evaluateAll((rows) => rows.map((r) => Array.from(r.cells, (c) => c.textContent)));
    const right = ['B', '0 → 1', '∅', 'B', '0'];
    const left = ['B', '1 → 0', 'B', '∅', '1'];
    assert.deepEqual(await visits(), [right, left, right, left]);
    await p.locator('#loop-wiring [data-diagram-bit]').click();
    assert.deepEqual(await visits(), [left, right, left, right]);
    assert.equal(await p.evaluate(() => window.__booklet.run.net.calls), 0);
    await p.locator('#physical-scope select[data-field=material]').selectOption('C');
    assert.deepEqual((await visits())[0], ['C', '1 → 0', 'C', '∅', '1']);
    await p.locator('#next-lesson').click();
    assert.equal(await p.inputValue('#chapter-picker'), 'direct-bit');
    assert(await p.locator('#loop-observation').isHidden());
    await p.locator('#prev-lesson').click();
    assert.equal(await p.inputValue('#chapter-picker'), 'direct-loop');
    assert.deepEqual(await visits(), [right, left, right, left]);
    assert.deepEqual([...chapters].sort(), Object.keys(chapterPages).sort());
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
    async function checkReader(id) {
      const scope = p.locator('#circuit-window');
      const stage = scope.locator(':is(canvas, #direct-diagram svg, .upper-grid, .rf-map):visible');
      await stage.first().waitFor();
      assert.equal(await stage.count(), 1, id + ' has a single stage');
      const controls = scope.locator('.playback:visible');
      assert.equal(await controls.count(), 1, id);
      assert.equal(await controls.locator('.primary').count(), 1, id);
      assert.equal(await controls.locator('button:not([data-action])').count(), 0, id);
      assert.deepEqual(
        await controls.locator('[data-action=step],[data-action=reset]').allTextContents(),
        ['Step', 'Reset'],
      );
      assert.equal(await controls.getByLabel('Simulation speed').count(), 1, id);
      assert.doesNotMatch(
        (await controls.locator('button').allTextContents()).join(' '),
        /\b(Drop|Place|Blind|Branch|INC|DECJZ|marble)\b/i,
      );
      assert.equal(await scope.locator('[data-layer][aria-pressed=true]:visible').count(), 1, id);
      assert.equal(await scope.locator('.view-options:visible').count(), 0, id);
      assert.equal(await p.locator('#lesson-close details[open]').count(), 0, id);
      const chapter = p.locator('#references #chapter');
      const [page] = chapterPages[id];
      assert(Number.isInteger(page) && page > 0, id);
      assert.equal(await chapter.count(), 1, id);
      assert.equal(await chapter.textContent(), 'PDF · ' + page, id);
      assert.equal(
        await chapter.getAttribute('href'),
        '/book/Universal-Marble-Computer-Fixed-Wiring.pdf#page=' + page,
        id,
      );
      if (id === 'direct-decjz') {
        const sources = p.locator('#engineering > summary');
        await sources.click();
        assert.equal(
          await p.locator('#references').getByRole('link', {name: 'Evidence'}).getAttribute('href'),
          'https://github.com/pauloabelha/umc/blob/main/research/vtech/lab/booklet/discharge/README.md',
        );
        await sources.click();
      }
      assert.equal(await p.locator('#component-panels > details > summary:visible').count(), 3, id);
      assert.equal(await scope.locator('.observations > summary:visible').count(), 1, id);
      const bounds = await stage.boundingBox();
      assert(bounds.width >= 300 && bounds.height >= 245, id + ' stage size');
    }
    const finish = async () => {
      await moreAction(p, '#finish');
      await p.waitForFunction(() => window.__booklet.run.done && !window.__booklet.queued);
      assert.match(await p.locator('#status').innerText(), /^PASS/);
    };
    for (const id of chapters) {
      await select(id);
      await checkReader(id);
      if(rfById.has(id)){
        assert.equal(await p.locator('[data-layer=physics]').getAttribute('data-availability'),id==='rf-bit'?'candidate':'open');
        continue; // Repeated calls, input changes and the three layers are tested by test-rf-reader-browser.
      }
      const physics = p.locator('[data-layer=physics]');
      const direct = id.startsWith('direct-');
      const device = ['merge', 'barrel', 'magnetic'].includes(id);
      const open = direct
        ? ['direct-fixed-counter', 'direct-bidirectional'].includes(id)
        : !device && id !== 'simple-loop';
      assert.equal(await physics.getAttribute('data-availability'), open ? 'open' : 'candidate', id);
      assert.equal(await p.locator('#physics-status').textContent(), open ? 'Unbuilt' : '', id);
      await p.locator('#component-book summary').first().click();
      await p.locator('#component-contract dl').first().waitFor();
      assert.equal(await p.locator('#loop-observation').isVisible(), id === 'direct-loop');
      if (id === 'direct-bit') {
        assert.match(await p.locator('#component-contract').innerText(), /4 × 3 × 3/);
        await p.getByText('Try a support stack').click();
        await p.getByLabel('Elevation').selectOption('3');
        assert.equal(await p.locator('.support-plan i').count(), 6);
        await p.getByLabel('Support cube').selectOption('B-02');
        assert.equal(await p.locator('.support-plan i[title^="B-02"]').count(), 6);
      }
      if (id === 'direct-shared') {
        assert.equal(await p.locator('#room-layout').inputValue(), 'shared');
        await p.locator('[data-child=merge0-out]').click();
        await p.locator('[data-child=P-lift3]').click();
        assert.match(await p.locator('#component-contract').innerText(), /\+3 levels/);
        await p.selectOption('#room-layout', 'reference');
        await p.locator('#component-book summary').first().click();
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
          const start = () => box.getByRole('button', {name: 'Run', exact: true}).click();
          await box.getByLabel('Simulation speed').selectOption('32');
          await start();
          await box.locator('canvas').first().waitFor();
          await p.waitForFunction((el) => Number(el.dataset.laps) >= 2, await box.elementHandle());
          await box.getByRole('button', {name: 'Pause', exact: true}).click();
          assert.equal(await box.getAttribute('data-result'), 'paused');
          await moreAction(box, '[data-action=cut]');
          await start();
          await p.waitForFunction((el) => el.dataset.result === 'fail', await box.elementHandle());
          assert.equal(await box.getAttribute('data-laps'), '0');
        }
      } else if (device) {
        await p.locator('#mechanism-physical-view canvas').waitFor();
      } else {
        assert.equal(await p.locator('[data-layer=source]').isHidden(), direct);
        assert.equal(await p.locator('[data-layer=isa]').isHidden(), direct);
        assert((await p.locator('[data-input-bit]').count()) > 0);
        if (!direct) {
          assert.equal(await p.locator('body').getAttribute('data-execution-layer'), 'source');
          for (const upper of ['source', 'isa']) {
            await layer(upper);
            if (id === 'loop') {
              await p.selectOption('#upper-speed', '2');
              await p.locator('#upper-play').click();
              await p.waitForFunction(() => document.querySelectorAll('#upper-log li').length > 1);
              await p.locator('#upper-play').click();
              assert.equal(await p.locator('#upper-play').innerText(), 'Resume');
              await p.locator('#upper-reset').click();
              assert.equal(await p.locator('#upper-log li').count(), 1);
            }
            await p.locator('#upper-step').click();
            if (id === 'loop') {
              const progress = await p.locator('#upper-progress').innerText();
              await layer('umc');
              await layer(upper);
              assert.equal(await p.locator('#upper-progress').innerText(), progress);
            }
            if (await p.locator('#upper-run').isEnabled()) await moreAction(p, '#upper-run');
            assert((await p.locator('#upper-log li').count()) > 1);
          }
        }
        await layer('umc');
        if (id === 'direct-loop') {
          assert(await p.locator('#loop-map').isHidden());
          assert(await p.locator('#loop-observation table').isVisible());
        }
        await p.locator('#cross').click();
        assert.equal(await p.evaluate(() => window.__booklet.run.net.calls), 1);
        await layer('native');
        const room = await p.evaluate(() => window.__booklet.run.net.kind !== 'ordinary-rockers');
        if (room && !open) await p.locator('#transport canvas').waitFor();
        else if (room) {
          await p.locator('#net').waitFor();
          assert(await p.locator('#room3d').isHidden());
          await viewTools(p);
          await p.locator('#view-room').click();
          await p.locator('#room3d').waitFor();
          assert(await p.locator('#net').isHidden());
          await viewTools(p);
          await p.locator('#view-circuit').click();
          await p.locator('#net').waitFor();
        } else await p.locator('#circuit-window canvas:visible').first().waitFor();
        const beforeNotes = await p.evaluate(() => window.__booklet.displayedContacts);
        await layer('physics');
        if (room && open) {
          const surface = p.locator('#physical-scope');
          assert.equal(await physics.getAttribute('aria-pressed'), 'true');
          assert.equal(await p.locator('[data-surface]:visible').count(), 1);
          assert.equal(await surface.locator('.component-figure').count(), 1);
          assert.equal(await p.locator('#circuit-window :is(canvas,.playback):visible').count(), 0);
          assert.equal(await p.locator('body').getAttribute('data-execution-layer'), 'none');
          assert.match(await surface.locator('.assembly-reason').innerText(), /handoffs|return tracks/);
          assert(await p.locator('#net').isHidden());
          await layer('physics');
          assert(await surface.isVisible());
          await layer('native');
          assert.equal(await p.evaluate(() => window.__booklet.displayedContacts), beforeNotes);
          assert.equal(await p.evaluate(() => window.__booklet.run.net.calls), 1);
          assert(await p.locator('#net').isVisible());
          assert(await p.locator('#physics-note').isHidden());
        } else await p.locator('#physical-scope canvas').waitFor();
        if (['direct-problem', 'direct-fixed-counter', 'direct-bidirectional', 'not'].includes(id)) {
          await layer('umc');
          await finish();
          const calls = await p.evaluate(() => window.__booklet.run.net.calls);
          const inlet = p.locator('#lower-controls [data-field=inlet]:visible');
          if (await inlet.count()) await inlet.selectOption('inc');
          await p.selectOption('#speed', '240');
          await p.locator('#run').click();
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
