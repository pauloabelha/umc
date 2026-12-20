import assert from 'node:assert/strict';
import {mkdir} from 'node:fs/promises';
import {chromium} from 'playwright';

const base=process.env.BASE_URL??'http://127.0.0.1:5173';
const output=process.env.SCREENSHOT_DIR;
if(output)await mkdir(output,{recursive:true});
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_BIN,
  args:['--enable-unsafe-swiftshader','--disable-dev-shm-usage']});
const cases=[
  {name:'desktop',viewport:{width:1280,height:900}},
  {name:'phone',viewport:{width:390,height:844},hasTouch:true,isMobile:true},
];
async function run({name,...options}) {
  const page=await browser.newPage(options), errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  const visibleStatus=text=>page.waitForFunction(t=>document.querySelector('#status')?.textContent===t,text);
  const click=id=>options.hasTouch?page.locator(id).tap():page.locator(id).click();
  const url=base+'/simulator/?component=two-bit-counter-physical&mode=gpu&scale=0.25';
  try {
    await page.goto(url);
    await page.bringToFront();
    await visibleStatus('Ready');
    assert.equal(await page.locator('#mode').inputValue(),'cpu');
    assert.equal(await page.locator('#scale').inputValue(),'1');
    assert.ok(await page.locator('#scale').isDisabled());
    assert.ok(await page.locator('#mode option[value=gpu]').isDisabled());
    assert.ok(await page.locator('#mode option[value=semantic]').isDisabled());
    assert.equal(await page.locator('.browser-card[aria-current=page]').getAttribute('data-category'),'Collision experiments');
    assert.ok(await page.locator('#physical-checkpoints').isVisible());
    assert.ok(await page.locator('#tracking').isHidden());
    assert.ok(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1));
    const clock=performance.now();
    await click('#run');
    await page.waitForFunction(()=>document.querySelector('#viewport')?.dataset.activeCellSource==='physical');
    await page.waitForFunction(()=>document.querySelector('#output')?.textContent==='2 of 8 confirmed'
      ||document.querySelector('#error')?.hidden===false,null,{timeout:180000});
    assert.ok(await page.locator('#error').isHidden());
    const wallSeconds=(performance.now()-clock)/1000;
    await click('#run');
    await visibleStatus('Paused');
    const events=await page.locator('#counter-events li').evaluateAll(rows=>rows.map(row=>({
      kind:row.dataset.event,label:row.querySelector('strong').textContent,meta:row.querySelector('span').textContent,
    })));
    assert.deepEqual(events,[
      {kind:'completed',label:'Increment 1 confirmed',meta:'1.948 s · 01'},
      {kind:'crest',label:'Fourth crest',meta:'17.206 s · 01'},
      {kind:'reentry',label:'Reader reentry',meta:'23.574 s · 01'},
      {kind:'completed',label:'Increment 2 confirmed',meta:'27.029 s · 10'},
    ]);
    assert.equal(await page.locator('#gate-state').textContent(),'10 = 2 · live carry state');
    const pausedAt=await page.locator('#elapsed').textContent();
    await page.waitForTimeout(150);
    assert.equal(await page.locator('#elapsed').textContent(),pausedAt);
    if(output)await page.locator('.stage').screenshot({path:`${output}/counter-${name}.png`});
    await click('#reset');
    await visibleStatus('Ready');
    assert.equal(await page.locator('#counter-events li').count(),0);
    await page.goto(base+'/simulator/?component=two-bit-counter&mode=cpu');
    await visibleStatus('Ready');
    assert.equal(await page.locator('#mode').inputValue(),'semantic');
    assert.ok(await page.locator('#physical-checkpoints').isHidden());
    assert.ok(await page.locator('#tracking').isVisible());
    assert.equal(await page.locator('#output-label').textContent(),'Output port');
    assert.equal(await page.locator('#stage-title').textContent(),'Two-bit counter · Level 1');
    assert.deepEqual(errors,[]);
    return {name,events,pausedAt,wallSeconds};
  } finally {await page.close();}
}
try {
  const results=[];
  for(const item of cases)if(!process.env.BROWSER_CASE||process.env.BROWSER_CASE===item.name)results.push(await run(item));
  assert.ok(results.length,'Select desktop or phone');
  console.log(JSON.stringify(results,null,2));
}
finally{await browser.close();}
