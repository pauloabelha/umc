import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {buildRF} from './rf-physics/board.mjs';
import {checkInventory} from './connected/contract.mjs';
import {overview} from './browser-tools.mjs';
const rig=await buildRF(1);checkInventory(rig);
const leaves=n=>n.children.length?n.children.flatMap(leaves):[n.id];
const expected=leaves(rig.component).sort();rig.dispose();
const browser=await chromium.launch({executablePath:process.env.CHROME_BIN,headless:true,args:['--no-sandbox','--enable-unsafe-swiftshader']});
try{
  for(const width of [390,1440]){
    const p=await browser.newPage({viewport:{width,height:900},hasTouch:width===390});
    const errors=[];p.on('pageerror',e=>errors.push(e.message));p.setDefaultTimeout(90000);
    await p.goto((process.env.UMC_URL??'http://127.0.0.1:5173')+'/research/vtech/lab/booklet/index.html?lesson=rf-bit&poses=10&layer=physics');
    const h=p.locator('#physical-scope'),canvas=h.locator('canvas[data-owners]');
    await canvas.waitFor();
    const owners=(await canvas.getAttribute('data-owners')).split(' ').sort();
    assert.deepEqual(owners,expected);
    assert.equal(await h.getAttribute('data-poses'),'10');
    const frame=await overview(canvas,expected.length);
    assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1));
    if(width===390){
      await h.getByRole('button',{name:'Prepare',exact:true}).click();
      await p.waitForFunction(el=>el.dataset.result==='waiting',await h.elementHandle());
      await h.getByLabel('Inlet').selectOption('READ');
      await h.getByLabel('Simulation speed').selectOption('max');
      await h.getByRole('button',{name:'Run',exact:true}).click();
      await p.waitForFunction(el=>['pass','fail'].includes(el.dataset.result),await h.elementHandle(),{timeout:180000});
      const state=await h.evaluate(el=>({...el.dataset}));
      assert.equal(state.result,'pass',JSON.stringify(state));assert.equal(state.observedExit,'R1');assert.equal(state.poses,'01');assert.equal(state.digit,'1');
      console.log('physical READ',state);
    }
    assert.deepEqual(errors,[]);console.log(width,expected.length,'parts',frame.pixels,'PASS');
    await p.close();
  }
}finally{await browser.close();}
