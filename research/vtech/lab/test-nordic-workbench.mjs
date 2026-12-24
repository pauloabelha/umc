import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
try {
  for(const width of [320,390,768,1440]){
    const page=await browser.newPage({viewport:{width,height:844}});
    await page.goto('http://127.0.0.1:4294/');
    await page.waitForURL('**/game-workbench.html');
    const layout=await page.evaluate(()=>({
      overflow:document.documentElement.scrollWidth>innerWidth,
      scope:getComputedStyle(document.querySelector('.intro .scope')).display,
      tile:document.querySelector('.square').getBoundingClientRect().width,
      compile:document.querySelector('#compile-umc').getBoundingClientRect().height,
      active:document.querySelector('.asm .active')?.textContent,
      title:document.querySelector('h1').textContent,
    }));
    assert.equal(layout.overflow,false);
    assert.notEqual(layout.scope,'none');
    assert.ok(layout.tile>=44 && layout.compile>=44);
    assert.match(layout.active,/000/);
    assert.match(layout.title,/Play the program/);
    console.log(width,'PASS responsive controls, visible scope, no horizontal overflow');
    await page.close();
  }
}finally{await browser.close();}
