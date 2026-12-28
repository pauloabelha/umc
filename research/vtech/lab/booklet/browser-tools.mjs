// Exercise the visible controls, including the summary a reader uses to reach them.
export async function setPanel(host, selector, open = true) {
  const panel = host.locator(selector + ':has(> summary:visible)');
  await panel.locator(':scope > summary').waitFor();
  const expanded = (await panel.getAttribute('open')) !== null;
  if (expanded !== open) await panel.locator(':scope > summary').click();
}

export const viewTools = (host, open) => setPanel(host, 'details.view-tools', open);
