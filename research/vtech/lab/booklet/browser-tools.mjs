import assert from 'node:assert/strict';

// Exercise the visible controls, including the summary a reader uses to reach them.
export async function setPanel(host, selector, open = true) {
  const panel = host.locator(selector + ':has(> summary:visible)');
  await panel.locator(':scope > summary').waitFor();
  const expanded = (await panel.getAttribute('open')) !== null;
  if (expanded !== open) await panel.locator(':scope > summary').click();
}

export const viewTools = (host, open) => setPanel(host, 'details.view-tools', open);

// Use the same optional actions a reader sees on the primary toolbar.
export async function moreAction(host, selector) {
  const more = host.locator('details.more-actions:visible');
  await more.locator('summary').click();
  await more.locator(selector).click();
}

// Check the rendered image as well as membership. A complete scene graph
// can still have clipped geometry or an empty canvas.
export async function overview(canvas, count) {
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
