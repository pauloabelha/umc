import {chromium} from 'playwright';
const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const page=await browser.newPage({viewport:{width,height:width===390?844:1050}});let errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(process.env.LAB_URL||'http://127.0.0.1:4288/research/vtech/lab/');await page.waitForFunction(()=>document.querySelector('#events').textContent.includes('PASS'),{},{timeout:30000});
 await page.screenshot({path:'/tmp/track-'+width+'.png',fullPage:true});await page.locator('#break-track').click();await page.waitForFunction(()=>document.querySelector('#events').textContent.includes('FAIL'),{},{timeout:30000});
 await page.getByText('Circuit ladder ↗').click();await page.waitForFunction(()=>window.__curriculum?.run?.spec.id==='closed-loop');await page.locator('#speed').selectOption('8');await page.waitForFunction(()=>document.querySelector('#status-value').textContent==='PASS',{},{timeout:90000});
 await page.screenshot({path:'/tmp/curriculum-'+width+'.png',fullPage:true});
 await page.locator('[data-id="two-bit-carry"]').click();await page.waitForFunction(()=>window.__curriculum?.run?.spec.id==='two-bit-carry'&&window.__curriculum?.run?.verdict==='pass',{},{timeout:30000});
 console.log(JSON.stringify({width,track:true,negative:true,loop:true,carry:true,errors}));
 if(errors.length)throw new Error(errors.join('\n'));await page.close();
}await browser.close();
