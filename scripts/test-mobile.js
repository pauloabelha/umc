import {chromium} from 'playwright';
import assert from 'node:assert/strict';
import {browserItems} from '../src/simulator/component-browser.js';

const base=process.env.BASE_URL||'http://127.0.0.1:5173';
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_BIN,
  args:['--enable-unsafe-swiftshader']});
try {
  const shelf=await browser.newPage();
  for(const item of browserItems) {
    await shelf.goto(base+item.href);
    await shelf.waitForFunction(()=>document.querySelector('#status').textContent==='Ready');
    assert.equal(await shelf.locator('.browser-card[aria-current="page"]').getAttribute('data-item'),item.id);
  }
  await shelf.getByRole('button',{name:'Build path',exact:true}).click();
  assert.deepEqual(await shelf.locator('.browser-card:visible strong').allTextContents(),
    ['Simple Loop','One-Bit Loop','Two-Bit Carry']);
  await shelf.close();
  for(const viewport of [{width:1280,height:800},{width:768,height:900},{width:390,height:844},{width:320,height:700}]) {
    const page=await browser.newPage({viewport,hasTouch:viewport.width<=768});
    const errors=[];
    page.on('pageerror',error=>errors.push(error.message));
    const box=page.locator('#viewport');
    const cell=()=>box.getAttribute('data-active-cell');
    const source=()=>box.getAttribute('data-active-cell-source');
    const waitStatus=text=>page.waitForFunction(x=>document.querySelector('#status').textContent===x,text);
    await page.goto(`${base}/simulator/?component=t-gate&mode=semantic`);
    await waitStatus('Ready');
    assert.equal(await cell(),'1,1,0');
    assert.equal(await source(),'semantic');
    assert.equal(await page.locator('#advanced-settings').evaluate(el=>el.open),viewport.width>720);
    assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
    assert.equal(await page.locator('.active-cell-readout').innerText(),'Route cell · 1, 1, 0');
    await page.locator('#step').click();
    await waitStatus('Completed');
    assert.equal(await cell(),'');
    assert.equal(await page.locator('.active-cell-readout').isVisible(),false);
    await page.locator('#inspect-time').evaluate(input=>{
      input.value=String(Number(input.max)/2);
      input.dispatchEvent(new Event('input'));
    });
    assert.equal(await cell(),'','undeclared internal cell must not be guessed');
    await page.locator('#inspect-time').evaluate(input=>{
      input.value='0'; input.dispatchEvent(new Event('input'));
    });
    assert.equal(await cell(),'1,1,0');
    await page.goto(`${base}/simulator/?component=t-gate&mode=cpu`);
    await waitStatus('Ready');
    await page.locator('#run').click();
    await page.waitForFunction(()=>document.querySelector('#viewport').dataset.activeCellSource==='physical');
    await page.waitForFunction(()=>{
      const data=document.querySelector('#viewport').dataset;
      return data.activeCellSource==='physical'&&data.activeCell&&data.activeCell!=='1,1,0';
    });
    assert.match(await page.locator('.active-cell-readout').innerText(),/^Center sample/);
    await page.goto(`${base}/simulator/?component=two-bit-counter&mode=cpu`);
    await waitStatus('Ready');
    assert.equal(await page.locator('#mode').inputValue(),'semantic');
    assert.ok(await page.locator('#mode option[value=cpu]').isDisabled());
    await page.locator('#step').click();
    await page.waitForFunction(()=>Number(document.querySelector('#inspect-time').max)>0);
    assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
    const filter=page.getByRole('button',{name:'Route experiments'});
    if(viewport.width<=768) await filter.tap(); else await filter.click();
    assert.equal(await page.locator('.browser-card:visible').count(),1);
    assert.equal(await page.locator('.browser-card:visible').getAttribute('data-item'),'two-bit-counter');
    if(viewport.width===390) {
      await page.goto(`${base}/simulator/?component=two-bit-carry&mode=cpu`);
      await waitStatus('Ready');
      await page.locator('#run').tap();
      await waitStatus('Completed');
      assert.match(await page.locator('#gate-state').innerText(),/^10 = 2/);
    }
    assert.deepEqual(errors,[]);
    await page.close();
  }
  console.log('PASS semantic and physical cell highlight on desktop and mobile');
} finally {await browser.close();}
