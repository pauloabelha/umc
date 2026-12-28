import {moreAction, viewTools} from './browser-tools.mjs';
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
    await viewTools(p);
    await p.locator('#inspect-room').click();
    const view = async (name) => {
      await viewTools(p);
      await p.locator('#view-' + name).click();
      await p.locator(name === 'room' ? '#room3d' : '#net').waitFor();
      assert.equal(await p.locator('.camera-tools:visible').count(), 1);
    };
    const cameraTool = async (selector) => {
      await viewTools(p);
      await p.locator(selector).click();
    };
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
    await p.locator('#net').waitFor();
    await view('room');
    const start = await data();
    assert.equal(start.mode, '3d');
    assert.equal(start.n, 1);
    assert.equal(start.edges, 3);
    assert(start.parts.includes('piece/D'));
    await view('circuit');
    // Orbit via the actual canvas gesture.
    await p.locator('#net').scrollIntoViewIfNeeded();
    const c = await p.locator('#net').boundingBox();
    await p.mouse.move(c.x + c.width / 2, c.y + c.height / 2);
    await p.mouse.down();
    await p.mouse.move(c.x + c.width / 2 + 50, c.y + c.height / 2 + 15, {steps: 4});
    await p.mouse.up();
    assert.notEqual((await data()).camera.yaw, start.camera.yaw);
    await cameraTool('#follow');
    assert((await data()).camera.follow);
    await moreAction(p, '#step');
    assert.equal((await data()).displayed, 1);
    // The 3D model, its voxelization and top view are actual displays, not
    // alternative execution engines. Merely switch views while paused.
    await view('room');
    const a = await data();
    await cameraTool('#room-blocks');
    const b = await data();
    assert.equal(b.calls, a.calls);
    assert.equal(b.displayed, a.displayed);
    assert.equal(b.parts, a.parts);
    assert(+b.voxels > 0);
    await view('circuit');
    await cameraTool('#top');
    assert.equal((await data()).mode, 'top');
    await view('room');
    await cameraTool('#room-top');
    await p.locator('#cross').click();
    assert((await data()).displayed > 1);
    await view('circuit');
    await cameraTool('#orbit');
    await view('room');
    await cameraTool('#room-orbit');
    await cameraTool('#room-follow');
    const state = await p.evaluate(() => JSON.parse(document.querySelector('#room3d').dataset.camera));
    assert(state.following);
    await cameraTool('#room-in');
    const zoom = await p.evaluate(
      () => JSON.parse(document.querySelector('#room3d').dataset.camera).zoom,
    );
    assert(zoom >= state.zoom);
    await viewTools(p, false);
    await p.screenshot({path: '/tmp/umc-booklet-3d-' + width + '.png', fullPage: true});
    // Direct and compiled models share the same 3-D graph renderer.
    await p.selectOption('#chapter-picker', 'not');
    await p.locator('[data-layer=native]').click();
    const d = await data();
    assert(d.n > 1);
    assert.equal(d.edges, 3 * d.n);
    await moreAction(p, '#step');
    assert.equal((await data()).displayed, 1);
    await cameraTool('#top');
    await view('room');
    const room = await p.locator('#room3d').evaluate((c) => JSON.parse(c.dataset.camera));
    assert.equal(room.zoom, 1);
    assert(!room.following && !room.focused && !room.top);
    assert.equal(await p.locator('#room-follow').getAttribute('aria-pressed'), 'false');
    await cameraTool('#room-top');
    await moreAction(p, '#finish');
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
    // Track actual painted text bounds. The four exits extend beyond the room grid.
    const net = p.locator('#net');
    await net.evaluate((canvas) => {
      const ctx = canvas.getContext('2d');
      const {fillRect, fillText} = ctx;
      ctx.fillRect = function (x, y, w, h) {
        if (w === canvas.width && h === canvas.height) canvas.exits = [];
        fillRect.apply(this, arguments);
      };
      ctx.fillText = function (text, x, y) {
        if (Object.hasOwn(window.__booklet.component.outletLines, text)) {
          const m = this.measureText(text);
          const inset = Math.min(x - m.actualBoundingBoxLeft, canvas.width - x - m.actualBoundingBoxRight,
            y - m.actualBoundingBoxAscent, canvas.height - y - m.actualBoundingBoxDescent);
          canvas.exits.push({text, inset});
        }
        fillText.apply(this, arguments);
      };
    });
    const checkFrame = async (projection) => {
      const {camera, mode} = await data();
      assert.equal(mode, projection);
      assert.equal(camera.zoom, 1);
      assert.equal(camera.follow, false);
      const exits = await net.evaluate((canvas) => canvas.exits);
      assert.equal(exits.length, 4);
      assert(exits.every(({inset}) => inset > 0), JSON.stringify(exits));
    };
    for (const id of ['direct-fixed-counter', 'direct-bidirectional']) {
      await p.selectOption('#chapter-picker', id);
      await p.locator('[data-layer=umc]').click();
      await net.waitFor();
      await checkFrame('3d');
      await cameraTool('#zoom-in');
      assert((await data()).camera.zoom > 1);
      await cameraTool('#overview');
      await checkFrame('3d');
      await cameraTool('#top');
      await checkFrame('top');
      await cameraTool('#follow');
      await cameraTool('#overview');
      await checkFrame('top');
    }
    assert.equal(errors.length, 0, errors.join(';'));
    assert(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
    console.log(width, 'PASS orbit, top, follow, contact, voxel identity, room zoom, four-exit framing, NOT', d.n, d.edges);
    await p.close();
  }
} finally {
  await browser.close();
}
