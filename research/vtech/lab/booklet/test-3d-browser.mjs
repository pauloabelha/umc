import {chromium} from 'playwright';
import assert from 'node:assert/strict';
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN,
  headless: true,
  args: ['--no-sandbox'],
});
try {
  for (const width of [390, 1440]) {
    const p = await browser.newPage({viewport: {width, height: 1000}}),
      errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(
      (process.env.UMC_URL ?? 'http://127.0.0.1:5197') +
        '/research/vtech/lab/booklet/index.html?lesson=direct-shared',
    );
    await p.waitForFunction(() => window.__booklet);
    await p.locator('[data-layer=native]').click();
    await p.locator('#inspect-room').click();
    const data = () =>
      p.evaluate(() => ({
        mode: document.querySelector('#net').dataset.view,
        n: Number(document.querySelector('#net').dataset.roomCount),
        edges: Number(document.querySelector('#net').dataset.edgeCount),
        camera: JSON.parse(document.querySelector('#net').dataset.camera),
        parts: document.querySelector('#room3d').dataset.geometryIds,
        voxels: document.querySelector('#room3d').dataset.voxelCount,
        calls: window.__booklet.run.net.calls,
        displayed: window.__booklet.displayedContacts,
      }));
    const start = await data();
    assert.equal(start.mode, '3d');
    assert.equal(start.n, 1);
    assert.equal(start.edges, 3);
    assert(start.parts.includes('piece/D'));
    // Orbit via the actual canvas gesture.
    await p.locator('#net').scrollIntoViewIfNeeded();
    const c = await p.locator('#net').boundingBox();
    await p.mouse.move(c.x + c.width / 2, c.y + c.height / 2);
    await p.mouse.down();
    await p.mouse.move(c.x + c.width / 2 + 50, c.y + c.height / 2 + 15, {steps: 4});
    await p.mouse.up();
    assert.notEqual((await data()).camera.yaw, start.camera.yaw);
    await p.locator('#follow').click();
    assert((await data()).camera.follow);
    await p.locator('#step').click();
    assert.equal((await data()).displayed, 1);
    // The 3D model, its voxelization and top view are actual displays, not
    // alternative execution engines. Merely switch views while paused.
    const a = await data();
    await p.locator('#room-blocks').click();
    const b = await data();
    assert.equal(b.calls, a.calls);
    assert.equal(b.displayed, a.displayed);
    assert.equal(b.parts, a.parts);
    assert(+b.voxels > 0);
    await p.locator('#top').click();
    assert.equal((await data()).mode, 'top');
    await p.locator('#room-top').click();
    await p.locator('#cross').click();
    assert((await data()).displayed > 1);
    await p.locator('#orbit').click();
    await p.locator('#room-orbit').click();
    await p.locator('#room-follow').click();
    const state = await p.evaluate(() => JSON.parse(document.querySelector('#room3d').dataset.camera));
    assert(state.following);
    await p.locator('#room-in').click();
    const zoom = await p.evaluate(
      () => JSON.parse(document.querySelector('#room3d').dataset.camera).zoom,
    );
    assert(zoom >= state.zoom);
    await p.screenshot({path: '/tmp/umc-booklet-3d-' + width + '.png', fullPage: true});
    // Direct and compiled models share the same 3-D graph renderer.
    await p.selectOption('#chapter-picker', 'not');
    await p.locator('[data-layer=native]').click();
    const d = await data();
    assert(d.n > 1);
    assert.equal(d.edges, 3 * d.n);
    await p.locator('#step').click();
    assert.equal((await data()).displayed, 1);
    await p.locator('#top').click();
    await p.locator('#room-top').click();
    await p.locator('#finish').click();
    await p.waitForFunction(() => window.__booklet.run.done && !window.__booklet.queued);
    const end = await p.evaluate(() => {
      return {
        status: document.querySelector('#status').textContent,
        value: document.querySelector('#value').textContent,
        contacts: window.__booklet.displayedContacts,
        actual: window.__booklet.run.net.contacts,
      };
    });
    assert(end.status.startsWith('PASS'), JSON.stringify(end));
    assert.equal(end.value, '1');
    assert.equal(end.contacts, end.actual);
    assert.equal(errors.length, 0, errors.join(';'));
    assert(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
    console.log(width, 'PASS orbit, top, follow, contact, voxel identity, room zoom, NOT', d.n, d.edges);
    await p.close();
  }
} finally {
  await browser.close();
}
