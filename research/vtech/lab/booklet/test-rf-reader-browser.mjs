import assert from 'node:assert/strict';
import {chromium} from 'playwright';
import {rfLessons,rfRows,rfState} from './rf-reader.mjs';
import {wiringLayout} from './rf-layout.mjs';
import {moreAction} from './browser-tools.mjs';
const base=process.env.UMC_URL??'http://127.0.0.1:5173';
const browser=await chromium.launch({executablePath:process.env.CHROME_BIN,args:['--no-sandbox','--enable-unsafe-swiftshader']});
try{
  let calls=0;
  for(const width of [390,1440]){
    const page=await browser.newPage({viewport:{width,height:900},hasTouch:width===390});
    const errors=[];page.on('pageerror',e=>errors.push(e.message));
    for(const spec of rfLessons){
      await page.goto(base+'/research/vtech/lab/booklet/index.html?lesson='+spec.id);
      const picks=page.locator('#'+spec.id+'-poses');
      await picks.waitFor();
      for(const state of [spec.poses[0],spec.poses.at(-1)]){
        await picks.selectOption(state);
        for(const layer of ['umc','native']){
          await page.locator('[data-layer='+layer+']').click();
          const host=page.locator('.rf-reader:visible');await host.waitFor();
          const node=spec.make(state),session=node.session();
          assert.equal(await host.getAttribute('data-poses'),state);
          const edges=await host.locator('.rf-wire').evaluateAll(es=>es.map(e=>[e.dataset.from,e.dataset.to]));
          assert.deepEqual(edges,wiringLayout(node).edges.map(({from,to})=>[from,to]));
          assert.equal(await host.locator('.rf-table tbody tr').count(),rfRows(spec).length);
          for(const inlet of [...node.inputs,...node.inputs]){
            if(node.inputs.length>1)await host.getByLabel('Inlet').selectOption(inlet);
            await host.getByRole('button',{name:'Step',exact:true}).click();
            if(await host.getAttribute('data-ready')!=='true')await moreAction(host,'[data-action=finish]');
            await page.waitForFunction(el=>el.dataset.ready==='true',await host.elementHandle());
            const result=session.run({[inlet]:[{id:'caller',material:'C'}]},{limit:2048});
            assert(result.ready);
            const expected=rfState(node,session.state);
            assert.equal(await host.getAttribute('data-value'),expected.value);
            assert.equal(await host.getAttribute('data-poses'),expected.poses);
            assert.equal(await host.getAttribute('data-exit'),Object.entries(result.outputs).flatMap(([p,ts])=>ts.map(t=>p+': '+t.material)).join(', '));
            calls++;
          }
          await host.getByRole('button',{name:'Reset',exact:true}).click();
          assert.equal(await host.getAttribute('data-poses'),state);
        }
      }
      if(spec.id==='rf-bit'){
        await page.getByText('Compare request order (Abelian test)').filter({visible:true}).click();
        await page.getByRole('button',{name:'Compare from 00'}).click();
        assert.match(await page.locator('.rf-reader:visible').innerText(),/R0, Done, R1.*XY = 01/s);
        assert.match(await page.locator('.rf-reader:visible').innerText(),/Done, R1, R1.*XY = 01/s);
      }
      await page.locator('[data-layer=physics]').click();
      if(spec.id==='rf-bit'){
        await page.locator('#physical-scope canvas[data-owners]').waitFor();
        assert.equal(await page.locator('body').getAttribute('data-execution-layer'),'physics');
      } else {
        assert.equal(await page.locator('body').getAttribute('data-execution-layer'),'none');
        assert.equal(await page.locator('#circuit-window :is(canvas,.playback):visible').count(),0);
        assert(await page.locator('#physical-scope .assembly-reason').isVisible());
      }
      await page.locator('[data-layer=native]').click();
      assert.equal(await page.locator('.rf-reader:visible').getAttribute('data-poses'),spec.poses.at(-1));
      assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1));
      assert.deepEqual(errors,[]);
      console.log(width,spec.id,'PASS');
    }
    await page.close();
  }
  console.log('Verified browser requests:',calls);
} finally{await browser.close();}
