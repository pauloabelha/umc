import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
const url=process.env.UMC_TEST_URL??'http://127.0.0.1:4298/';
try{
 for(const width of [320,390,1440]){
  const page=await browser.newPage({viewport:{width,height:844}}),errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.goto(url);await page.waitForURL('**/game-workbench.html');
  await page.locator('#compile-umc').click();await page.waitForFunction(()=>window.__gameWorkbench?.plan);
  assert.equal(await page.locator('#vtech-status').innerText(),'NOT COMPILED · blocked');
  assert.ok(await page.locator('#zoom-instruction').isDisabled());
  await page.locator('#game-speed').selectOption('watch');await page.locator('#game-board button').nth(4).click();
  await page.waitForFunction(()=>window.__gameWorkbench.transfer?.progress>0);
  await page.locator('#game-pause').click();
  const remember=()=>{const w=window.__gameWorkbench;window.__zoomBefore={ideal:w.machine.bits.slice(),crossings:w.machine.crossings,lower:w.lowerSnapshot,progress:w.transfer?.progress};};
  const unchanged=()=>{const w=window.__gameWorkbench,a=window.__zoomBefore,b=w.lowerSnapshot;return a.crossings===w.machine.crossings&&a.progress===w.transfer?.progress&&a.ideal.every((v,i)=>v===w.machine.bits[i])&&a.lower.bits.every((v,i)=>v===b.bits[i])&&a.lower.stages.every((v,i)=>v===b.stages[i])&&a.lower.contacts===b.contacts&&a.lower.cursor===b.cursor&&a.lower.debt===b.debt&&JSON.stringify(a.lower.pending)===JSON.stringify(b.pending);};
  await page.evaluate(remember);await page.locator('#zoom-instruction').click();assert.match(await page.locator('#zoom-status').innerText(),/^PASS · PC 0/);
  assert.equal(await page.evaluate(unchanged),true);
  const first=await page.evaluate(()=>{const r=window.__gameWorkbench.zoomReport;return {count:r.runs.length,sites:r.runs[0].retainedBits,crossings:r.runs[0].crossings,contacts:r.runs.map(x=>x.contacts),log:r.runs[0].firstRoom.length};});
  assert.equal(first.count,5);assert.equal(first.sites,165760);assert.ok(first.crossings>0&&first.log>0);
  await page.locator('#finish-move').click();await page.waitForFunction(()=>!window.__gameWorkbench.busy);
  assert.equal(await page.evaluate(()=>window.__gameWorkbench.machine.crossings),12988);
  assert.match(await page.locator('#game-board button').nth(4).getAttribute('aria-label'),/X/);
  await page.evaluate(remember);await page.locator('#zoom-instruction').click();assert.match(await page.locator('#zoom-status').innerText(),/→ HALT/);
  assert.equal(await page.evaluate(unchanged),true);
  const live=await page.evaluate(()=>{const s=window.__gameWorkbench.lowerSnapshot;return {calls:s.calls,contacts:s.contacts,debt:s.debt,base:s.baseCost};});
  assert.equal(live.calls,12988);assert.equal(live.contacts+live.debt,live.base);
  await page.locator('#game-speed').selectOption('1');await page.locator('#game-board button').nth(0).click();
  await page.waitForFunction(()=>window.__gameWorkbench.machine.crossings>12988);
  assert.equal(await page.evaluate(()=>window.__gameWorkbench.lowerSnapshot.calls),12989);
  await page.locator('#finish-move').click();await page.waitForFunction(()=>!window.__gameWorkbench.busy);
  assert.match(await page.locator('#game-board button').nth(0).getAttribute('aria-label'),/O/);
  const two=await page.evaluate(()=>{const w=window.__gameWorkbench,s=w.lowerSnapshot;return {calls:s.calls,contacts:s.contacts,debt:s.debt,base:s.baseCost,ideal:w.machine.crossings,overflow:document.documentElement.scrollWidth>innerWidth};});
  assert.equal(two.calls,two.ideal);assert.equal(two.contacts+two.debt,two.base);assert.equal(two.overflow,false);
  await page.screenshot({path:'/tmp/umc-gate0-zoom-ui-'+width+'.png',fullPage:true});
  await page.locator('#game-reset').click();assert.ok(await page.locator('#zoom-instruction').isDisabled());assert.equal(await page.evaluate(()=>window.__gameWorkbench.lowerSnapshot.contacts),0);
  assert.deepEqual(errors,[]);console.log(width,'PASS paused replay, five schedules, complete move, retained next-move state, reset',JSON.stringify({first,live,two}));
  await page.close();
 }
}finally{await browser.close();}
