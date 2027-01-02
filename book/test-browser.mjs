import assert from 'node:assert/strict';
import fs from 'node:fs';
import {createHash} from 'node:crypto';
import {chromium} from 'playwright';
import {fixtureKeys} from './fixtures.mjs';
const edition=JSON.parse(fs.readFileSync(new URL('./edition.json',import.meta.url),'utf8'));
const pdf=fs.readFileSync(new URL('../research/vtech/papers/umc-course/'+edition.pdf,import.meta.url));
assert.equal(createHash('sha256').update(pdf).digest('hex'),edition.sha256);
const origin=process.env.UMC_URL??'http://127.0.0.1:4187';
const browser=await chromium.launch({executablePath:process.env.CHROME_BIN??'/usr/bin/chromium',headless:true,args:['--no-sandbox','--enable-unsafe-swiftshader']});
try{
  for(const width of [390,1440]){
    const p=await browser.newPage({viewport:{width,height:900},hasTouch:width===390});
    const errors=[];p.on('pageerror',e=>errors.push(e.message));
    await p.goto(origin+'/book/#loop');
    await p.locator('h1').waitFor();
    assert.equal(await p.locator('h1').textContent(),'The one-bit loop');
    assert.match(await p.locator('#chapter').innerText(),/The marble run circuit above can run a program that writes the string 01010101/);
    await p.waitForFunction(()=>{const c=document.querySelector('figure canvas');return c&&c.dataset.rendered==='true'&&c.width>300&&c.height>300},null,{timeout:30000});
    const pixels=await p.locator('figure canvas').first().evaluate(c=>{const d=c.getContext('2d').getImageData(0,0,c.width,c.height).data;let nonwhite=0;for(let i=0;i<d.length;i+=4)if(d[i]<230||d[i+1]<230||d[i+2]<230)nonwhite++;return nonwhite});
    assert(pixels>1000,'Blank canonical PDF diagram: '+pixels);
    assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),'Reader overflow');
    await p.getByRole('button',{name:'Run bit',exact:true}).click();
    const f=p.frameLocator('iframe');
    await f.locator('#chapter-title').waitFor({state:'attached'});
    await f.locator('[data-layer=native][aria-pressed=true]').waitFor();
    assert.equal(await f.locator('#chapter-title').textContent(),'Bit');
    const stock=f.locator('#stock-view');await stock.locator('canvas').waitFor();
    await f.locator('#cross').click(); assert.equal(await stock.getAttribute('data-pose'),'1');
    assert(await f.locator('html').evaluate(el=>el.classList.contains('book-embed')));
    await f.locator('[data-layer=physics]').click();
    await f.locator('#physical-scope canvas').waitFor({timeout:45000});
    const controls=f.locator('#physical-scope');
    await f.locator('#physical-scope[data-result=ready]').waitFor();
    for(let i=1;i<=3;i++){
      await controls.getByRole('button',{name:'Run',exact:true}).click();
      await f.locator('#physical-scope[data-drops="'+i+'"][data-result=pass]').waitFor({timeout:30000});
      assert.equal(await controls.getAttribute('data-pose'),String(i%2));
    }
    if(width===390)await p.screenshot({path:'/tmp/umc-web-mobile-test.png'});
    await p.getByRole('button',{name:'Close',exact:true}).click();
    assert.equal(await p.locator('iframe').count(),0);
    for(const s of edition.sections){
      await p.evaluate(id=>location.hash=id,s.id);
      await p.waitForFunction(expected=>document.title.startsWith(expected+' ·'),s.title);
      const expected=new Set(s.blocks.flatMap(b=>[...(b.lessons||[]),...fixtureKeys(b)])).size;
      assert.equal(await p.locator('.sim-window button').count(),expected,s.id);
      assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),s.id+' overflow');
    }
    await p.goto(origin+'/book/#page-5');
    for (const label of ['Track','Ramp','Elevator']) {
      await p.getByRole('button',{name:'Run '+label,exact:true}).click();
      const leaf=p.frameLocator('iframe');
      await leaf.locator('#fixture canvas').waitFor();
      await leaf.getByRole('button',{name:'Run',exact:true}).click();
      await leaf.locator('#fixture[data-result=pass][data-drops="1"]').waitFor();
      await leaf.getByRole('button',{name:'VTech physics'}).click();
      await leaf.locator('#fixture[data-result=ready] canvas').waitFor();
      await leaf.getByRole('button',{name:'Run',exact:true}).click();
      await leaf.locator('#fixture[data-result=pass][data-drops="1"]').waitFor({timeout:30000});
      await p.getByRole('button',{name:'Close',exact:true}).click();
    }
    await p.goto(origin+'/book/#page-8');
    await p.getByRole('button',{name:'Run Transport',exact:true}).click();
    const trans=p.frameLocator('iframe');
    const tHost=trans.locator('#fixture');
    await tHost.locator('canvas').waitFor();
    await trans.getByRole('button',{name:'Step',exact:true}).click();
    await trans.locator('#fixture[data-contacts="back-track.out"]').waitFor();
    await trans.getByRole('button',{name:'Step',exact:true}).click();
    await trans.locator('#fixture[data-contacts="back-track.out,bend-3.out"]').waitFor();
    await trans.getByRole('button',{name:'Step',exact:true}).click();
    await trans.locator('#fixture[data-result=pass][data-contacts="back-track.out,bend-3.out,return-track.out"]').waitFor();
    await trans.getByRole('button',{name:'VTech physics'}).click();
    await trans.locator('#fixture[data-result=ready] canvas').waitFor();
    await trans.getByRole('button',{name:'Run',exact:true}).click();
    await trans.locator('#fixture[data-result=pass]').waitFor({timeout:30000});
    await trans.locator('#profile').selectOption('descending');
    await trans.locator('#fixture[data-result=ready] canvas').waitFor();
    await trans.getByRole('button',{name:'Run',exact:true}).click();
    await trans.locator('#fixture[data-result=fail]').waitFor({timeout:30000});
    assert.match(await tHost.innerText(),/escaped/);
    await trans.locator('#profile').selectOption('ascending');
    await trans.locator('#fixture[data-result=ready] canvas').waitFor();
    await trans.getByRole('button',{name:'Run',exact:true}).click();
    await trans.locator('#fixture[data-result=pass]').waitFor({timeout:30000});
    await p.getByRole('button',{name:'Close',exact:true}).click();
    await p.getByRole('button',{name:'Run simple loop',exact:true}).click();
    const loop=p.frameLocator('iframe');await loop.locator('[data-layer=physics]').click();
    const phys=loop.locator('#physical-scope');await phys.locator('canvas').waitFor();
    await phys.getByLabel('Simulation speed').selectOption('32');
    await phys.getByRole('button',{name:'Run',exact:true}).click();
    await phys.locator('[data-action=pause]').waitFor();
    const activeFrame=await (await p.locator('iframe').elementHandle()).contentFrame();
    await activeFrame.waitForFunction(()=>Number(document.querySelector('#physical-scope').dataset.laps)>=2,null,{timeout:45000});
    await phys.getByRole('button',{name:'Pause',exact:true}).click();
    await p.getByRole('button',{name:'Close',exact:true}).click();
    await p.goto(origin+'/book/#page-58');
    await p.getByRole('button',{name:'Run rf bit',exact:true}).click();
    const rf=p.frameLocator('iframe');
    await rf.locator('[data-layer=native][aria-pressed=true]').waitFor();
    await rf.locator('[data-layer=physics]').click();
    await rf.locator('#physical-scope canvas').waitFor({timeout:60000});
    // Verify unavailable physical assemblies remain an explicit scope, not a fake animation.
    await p.goto(origin+'/book/#decjz');await p.getByRole('button',{name:'Run rf decjz',exact:true}).click();
    const unsupported=p.frameLocator('iframe');
    await unsupported.locator('[data-layer=native][aria-pressed=true]').waitFor();
    await unsupported.locator('[data-layer=physics]').click();
    await unsupported.locator('#physical-scope').waitFor({state:'visible'});
    assert.match(await unsupported.locator('#physical-scope').innerText(),/No connected physics assembly|not yet|needs verification|unbuilt|need connected return tracks/i);
    assert.equal(await unsupported.locator('#physical-scope canvas').count(),0);
    assert.deepEqual(errors,[]);
    console.log(width,'px 20 sections, canonical figure, three exact transport fixtures, Bit and RF physics, honest open physics PASS');
    await p.close();
  }
}finally{await browser.close()}
