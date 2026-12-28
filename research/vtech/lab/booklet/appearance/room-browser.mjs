import {moreAction, viewTools} from '../browser-tools.mjs';
import {chromium} from 'playwright';
import assert from 'node:assert/strict';

const base = process.env.UMC_URL ?? 'http://127.0.0.1:4173';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
});
try {
  for (const [width, software] of [
    [390, false],
    [1440, false],
    [390, true],
  ]) {
    const page = await browser.newPage({viewport: {width, height: 960}, hasTouch: width === 390});
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    if (software)
      await page.addInitScript(() => {
        const get = HTMLCanvasElement.prototype.getContext;
        HTMLCanvasElement.prototype.getContext = function (type, ...args) {
          return type === 'webgl2' ? null : get.call(this, type, ...args);
        };
      });
    await page.goto(base + '/research/vtech/lab/booklet/index.html?lesson=direct-shared');
    await page.locator('[data-layer=native]').click();
    await viewTools(page);
    await page.locator('#inspect-room').click();
    await viewTools(page);
    await page.locator('#view-room').click();
    const canvas = page.locator('#room3d');
    await canvas.scrollIntoViewIfNeeded();
    const sample = () =>
      canvas.evaluate((c) => {
        const data = c.getContext('2d').getImageData(0, 0, c.width, c.height).data;
        let chromatic = 0;
        for (let i = 0; i < data.length; i += 4)
          if (Math.max(...data.slice(i, i + 3)) - Math.min(...data.slice(i, i + 3)) > 60) chromatic++;
        return {...c.dataset, chromatic, calls: window.__booklet.run.net.calls};
      });
    const start = await sample();
    assert.equal(start.appearance, software ? 'geometry' : 'parts');
    assert.equal(start.geometryIds.split('|').length, 12);
    assert.equal(start.unbuiltSegmentCount, '20');
    assert(start.chromatic > 200);
    const point = JSON.parse(start.pickProbe),
      box = await canvas.boundingBox();
    await canvas.click({position: {x: point.x * box.width, y: point.y * box.height}});
    const focused = await sample();
    assert.equal(focused.selectedOwner, point.owner);
    assert(focused.chromatic > 1000);
    await viewTools(page);
    await page.locator('#room-geometry').click();
    const geometry = await sample();
    assert.equal(geometry.appearance, 'geometry');
    assert.equal(geometry.camera, focused.camera);
    if (!software) assert.notEqual(geometry.chromatic, focused.chromatic);
    for (const [button, mode] of [
      ['blocks', 'voxels'],
      ['orbit', start.appearance],
      ['top', start.appearance],
    ]) {
      await page.locator('#room-' + button).click();
      const result = await sample();
      assert.equal(result.appearance, mode);
      assert.equal(result.geometryIds, start.geometryIds);
      assert.equal(result.calls, start.calls);
      assert.equal(result.selectedOwner, focused.selectedOwner);
    }
    await page.locator('#room-reset').click();
    await page.locator('#room-orbit').click();
    await viewTools(page, false);
    await moreAction(page, '#step');
    assert((await sample()).calls > start.calls);
    assert.deepEqual(errors, []);
    console.log(
      width,
      start.appearance,
      'PASS visible room, picking, projection, pose, geometry and voxel owner IDs',
    );
    await page.close();
  }
} finally {
  await browser.close();
}
