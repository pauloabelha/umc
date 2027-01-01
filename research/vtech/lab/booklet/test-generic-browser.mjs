// A private, unregistered circuit. Only the browser test knows its names.
// Build one in-memory module graph so the assembly plans share a WeakMap.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {build} from 'esbuild';
import {chromium} from 'playwright';

// Exercise the toolbar in isolation too. This invented protocol uses
// identifiers and a type alphabet that do not occur in the kit.
function probe(playback, portFields) {
  const panel = document.createElement('section');
  panel.id = 'probe';
  document.body.append(panel);
  const inputs = ['north', 'south', 'bypass'];
  const types = ['slow', 'fast', 'reverse'];
  const component = {inputs, inputTypes: {north: ['slow'], south: ['fast'], bypass: types}};
  const trace = [];
  const bar = playback(panel, {
    fields: portFields(component),
    prepare: () => bar.update({phase: 'ready'}),
    run: (values) => {
      trace.push(values);
      bar.update({phase: 'running'});
    },
    pause: () => bar.update({phase: 'paused'}),
    resume: () => bar.update({phase: 'running'}),
    step: () => bar.update({phase: 'ready', fields: {material: {allowed: ['reverse']}}}),
    reset: () => bar.update({phase: 'prepare', canStep: false}),
  });
  bar.update({phase: 'prepare', canStep: false});
  window.probe = {trace, bar};
}

function inspect(bindContract, leaf, compose) {
  window.wideRegister = () => {
    window.contacts = 0;
    const bits = Array.from({length: 64}, (_, i) => leaf({
      id: 'bit' + i, inputs: ['in'], outputs: ['out'], initial: 0, probe: {binary: true},
      receive({token, value}) {
        window.contacts++;
        return {value: 1 - value, output: 'out', emitted: [token], held: []};
      },
    }));
    bindContract(compose({
      id: 'wide', kind: 'Test register', children: bits, inputs: ['in'], outputs: ['out'],
      wires: [
        {from: 'wide.in', to: 'bit0.in'}, {from: 'bit0.out', to: 'wide.out'},
        ...bits.slice(1).map(({id}) => ({from: id + '.out', to: id + '.in'})),
      ],
    }));
  };
  const wheel = leaf({
    id: 'wheel',
    kind: 'Ternary wheel',
    initial: 2,
    inputs: ['push'],
    outputs: ['wrap', 'advance'],
    state: 'Phase modulo three.',
    transition: 'B advances one step. C advances two.',
    receive({token, value, held}) {
      const next = (value + (token.material === 'B' ? 1 : 2)) % 3;
      return {value: next, output: next === 0 ? 'wrap' : 'advance', emitted: [token], held};
    },
  });
  const unit = compose({
    id: 'unit',
    kind: 'Phase selector',
    inputs: ['turn'],
    outputs: ['home', 'away'],
    children: [wheel],
    wires: [
      {from: 'unit.turn', to: 'wheel.push'},
      {from: 'wheel.wrap', to: 'unit.home'},
      {from: 'wheel.advance', to: 'unit.away'},
    ],
  });
  const chute = leaf({
    id: 'chute',
    kind: 'Feeder',
    inputs: ['top'],
    outputs: ['base'],
    receive: ({token, value, held}) => ({value, output: 'base', emitted: [token], held}),
  });
  bindContract(
    compose({
      id: 'bench',
      kind: 'Indexing bench',
      inputs: ['feed'],
      outputs: ['origin', 'offset'],
      children: [chute, unit],
      wires: [
        {from: 'bench.feed', to: 'chute.top'},
        {from: 'chute.base', to: 'unit.turn'},
        {from: 'unit.home', to: 'bench.origin'},
        {from: 'unit.away', to: 'bench.offset'},
      ],
    }),
  );
}

const html = await readFile(new URL('./index.html', import.meta.url), 'utf8');
const {outputFiles} = await build({
  stdin: {
    resolveDir: fileURLToPath(new URL('.', import.meta.url)),
    contents: `
      import './style.css';
      import {bindContract} from './component-page.mjs';
      import {playback,portFields} from './controls.mjs';
      (${probe})(playback,portFields);
      import {straightTrack} from '../../../../src/components/straight-track.js';
      window.guide = placed => {
        const guide = straightTrack();
        bindContract(placed ? guide.instantiate('bench') : guide);
      };
      import {leaf, compose} from '../../../../src/assembly.js';
      (${inspect})(bindContract, leaf, compose);
    `,
  },
  bundle: true,
  write: false,
  outfile: 'generic-browser.js',
});
const browser = await chromium.launch({executablePath: process.env.CHROME_BIN, args: ['--no-sandbox']});
try {
  for (const width of [390, 1440]) {
    const page = await browser.newPage({viewport: {width, height: 900}, hasTouch: width === 390});
    page.setDefaultTimeout(5000);
    const errors = [];
    page.on('pageerror', (error) => errors.push(error.message));
    await page.evaluate((markup) => {
      const reader = new DOMParser().parseFromString(markup, 'text/html');
      document.body.append(reader.querySelector('#component-panels'));
    }, html);
    await page.addStyleTag({content: outputFiles.find((f) => f.path.endsWith('.css')).text});
    await page.addScriptTag({content: outputFiles.find((f) => f.path.endsWith('.js')).text});
    const panel = page.locator('#probe');
    const click = (key) => panel.locator('[data-action=' + key + ']').click();
    const inlet = panel.getByLabel('Inlet'),
      material = panel.getByLabel('Type');
    assert(await inlet.isDisabled());
    assert(await panel.locator('[data-action=step]').isDisabled());
    await click('prepare');
    assert.equal(await material.inputValue(), 'slow');
    assert.equal(await material.locator('option:disabled').count(), 2);
    await inlet.selectOption('south');
    assert.equal(await material.inputValue(), 'fast');
    assert.equal(await material.locator('option:disabled').count(), 2);
    await inlet.selectOption('bypass');
    assert.equal(await material.inputValue(), 'fast');
    assert.equal(await material.locator('option:disabled').count(), 0);
    await material.selectOption('fast');
    const primary = await panel.locator('.primary').elementHandle();
    await click('run');
    assert(await inlet.isDisabled());
    await click('pause');
    assert(await material.isDisabled());
    await click('resume');
    await click('step');
    assert.equal(await inlet.inputValue(), 'bypass');
    assert.equal(await material.inputValue(), 'reverse');
    assert.equal(await inlet.locator('option:disabled').count(), 2);
    assert.equal(await material.locator('option:disabled').count(), 2);
    await click('run');
    assert.deepEqual(await page.evaluate(() => window.probe.trace), [
      {inlet: 'bypass', material: 'fast'},
      {inlet: 'bypass', material: 'reverse'},
    ]);
    assert(await primary.evaluate((el) => el === document.querySelector('#probe .primary')));
    // Both materials are legal somewhere. Only one is ready per inlet.
    await page.evaluate(() => window.probe.bar.update({admissions: [
      {port: 'north', material: 'fast'}, // outside the declared boundary
      {port: 'south', material: 'fast'},
      {port: 'bypass', material: 'slow'},
    ]}));
    assert.equal(await inlet.inputValue(), 'bypass');
    assert.equal(await material.inputValue(), 'slow');
    assert.equal(await material.locator('option:disabled').count(), 2);
    assert.deepEqual(await inlet.locator('option:disabled').evaluateAll(opts => opts.map(o => o.value)), ['north']);
    await inlet.selectOption('south');
    assert.equal(await material.inputValue(), 'fast');
    await page.evaluate(() => window.probe.bar.update({admissions: []}));
    assert(await panel.locator('.primary').isDisabled());
    assert(await panel.locator('[data-action=step]').isDisabled());
    assert.equal(await page.evaluate(() => window.probe.trace.length), 2);
    await page.evaluate(() => window.probe.bar.update({phase: 'ready', fields: {inlet: {allowed: []}}}));
    assert(await panel.locator('.primary').isDisabled());
    await page.evaluate(() => window.probe.bar.update({phase: 'failed'}));
    assert(await panel.locator('[data-action=step]').isDisabled());
    await click('reset');
    assert(await panel.locator('[data-action=prepare]').isEnabled());
    await panel.evaluate((el) => el.remove());
    const book = page.locator('#component-book');
    const rules = page.locator('#component-semantics');
    const figure = rules.locator('.case-study .component-figure');
    const rows = rules.locator('tbody tr');
    const current = rules.locator('tbody tr[aria-current=true]');
    const cells = (tr) => tr.locator('td').allTextContents();
    const fit = async () => {
      assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1));
      assert(await figure.evaluate((el) => el.offsetHeight > 0 && el.scrollWidth <= el.clientWidth + 1));
    };
    await book.locator('summary').click();
    await book.locator('[data-child=unit]').waitFor();
    assert.deepEqual(await cells(book.locator('tr').filter({hasText: 'chute.base'})), [
      'chute.base',
      'unit.turn',
    ]);
    await rules.locator('summary').click();
    await figure.waitFor();
    assert.deepEqual(await cells(current), ['feed: B', '2', '0', 'origin: B']);
    await rules.locator('.audit-modes summary').click();
    await rules.locator('[data-mode=single]').click();
    assert.deepEqual(await cells(current), ['feed', 'B', '2', 'origin', 'B', '0', '2']);
    assert.deepEqual(
      await figure.locator('[data-port]').evaluateAll((ports) => ports.map((p) => p.dataset.port)),
      ['feed', 'origin', 'offset'],
    );
    assert.equal(await rows.count(), 2);
    await rules.getByRole('button', {name: 'Next transition'}).click();
    assert.deepEqual(await cells(current), ['feed', 'C', '2', 'offset', 'C', '1', '2']);
    assert.equal(await figure.locator('.cf-state').textContent(), '2→1');
    assert.equal(await figure.locator('[data-port=offset] [data-material=C]').count(), 1);
    assert.equal(await figure.locator('[data-port=origin] [data-material]').count(), 0);
    await fit();
    await rules.getByRole('button', {name: 'Previous transition'}).click();
    assert.equal(await figure.locator('.cf-state').textContent(), '2→0');
    await book.locator('[data-child=unit]').click();
    assert.deepEqual(await cells(current), ['turn: B', '2', '0', 'home: B']);
    await rules.locator('.audit-modes summary').click();
    await rules.locator('[data-mode=single]').click();
    assert.deepEqual(await cells(current), ['turn', 'B', '2', 'home', 'B', '0', '1']);
    await book.locator('[data-child=wheel]').click();
    assert.equal(await book.locator('summary span').textContent(), 'Leaf');
    assert.equal(await figure.locator('.cf-kind').textContent(), 'Ternary wheel');
    await rules.locator('.audit-modes summary').click();
    await rules.locator('[data-mode=single]').click();
    await rows.nth(1).press('Enter');
    assert.deepEqual(await cells(current), ['push', 'C', '2', 'advance', 'C', '1', '1']);
    await rules.locator('[data-mode=idle]').click();
    assert.deepEqual(await cells(current), ['∅', '∅', '2', '∅', '∅', '2', '1']);
    await fit();
    await book.getByRole('button', {name: 'bench ›'}).click();
    assert.equal(await book.locator('summary span').textContent(), 'Composite');
    assert.deepEqual(await cells(current), ['feed: B', '2', '0', 'origin: B']);
    await rules.locator('.audit-modes summary').click();
    await rules.locator('[data-mode=single]').click();
    assert.deepEqual(await cells(current), ['feed', 'B', '2', 'origin', 'B', '0', '2']);
    const action = (key) => rules.locator('[data-action=' + key + ']').click();
    await action('live');
    const phase = () => figure.locator('.cf-state').textContent();
    await action('run');
    assert.equal(await phase(), '2→0');
    assert.match(await rules.locator('output').innerText(), /2 rounds/);
    assert.equal(await figure.locator('[data-port=origin] [data-material=B]').count(), 1);
    await action('run');
    assert.equal(await phase(), '0→1');
    await rules.locator('.component-run select').selectOption('C');
    await action('step');
    assert.match(await rules.locator('output').innerText(), /running/);
    await action('step');
    assert.equal(await phase(), '1→0');
    assert.equal(await figure.locator('[data-port=origin] [data-material=C]').count(), 1);
    await book.locator('[data-child=unit]').click();
    await action('live');
    await action('run');
    assert.match(await rules.locator('output').innerText(), /1 round$/);
    await book.getByRole('button', {name: 'bench ›'}).click();
    await action('live');
    assert.equal(await phase(), '1→0');
    await action('reset');
    assert.equal(await phase(), '2');
    await fit();
    await page.evaluate(() => window.wideRegister());
    await rules.locator('summary').click();
    const next = rules.getByRole('button', {name: 'Next page'});
    await next.waitFor();
    const count = await rows.count();
    assert(count > 1 && count <= 128);
    assert.equal(await page.evaluate(() => window.contacts), count + 1);
    const first = await cells(current);
    await next.click();
    assert.notDeepEqual(await cells(current), first);
    await rules.getByRole('button', {name: 'Previous page'}).click();
    assert.deepEqual(await cells(current), first);
    assert.equal(await page.evaluate(() => window.contacts), 2 * count + 1);
    for (const placed of [false, true]) {
      await page.evaluate(value => window.guide(value), placed);
      await rules.locator('summary').click();
      await action('live');
      await action('run');
      assert.match(await rules.locator('output').innerText(), /1 round$/);
      assert.equal(await figure.locator('[data-port=out] [data-material=B]').count(), 1);
    }
    assert.deepEqual(errors, []);
    console.log(width, 'unregistered composite, nested wheel and case picker passed');
    await page.close();
  }
} finally {
  await browser.close();
}
