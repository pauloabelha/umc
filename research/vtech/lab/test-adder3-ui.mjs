import {chromium} from 'playwright';import assert from 'node:assert/strict';import {pathToFileURL} from 'node:url';import {resolve} from 'node:path';
const b=await chromium.launch({executablePath:process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE,headless:true,args:['--no-sandbox','--allow-file-access-from-files','--disable-webgl']});
try{
 const p=await b.newPage({viewport:{width:390,height:844},hasTouch:true,isMobile:true}),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto(process.env.ADDER_TEST_URL??pathToFileURL(resolve('dist/research/vtech/lab/adder3.html')).href);
 await p.waitForFunction(()=>document.querySelectorAll('.site').length===102&&document.querySelector('#adder-scene').dataset.leafCount==='714');
 assert.ok(await p.locator('#adder-scene').isVisible());
 assert.equal(await p.locator('#all-3d').getAttribute('aria-pressed'),'true');
 await p.locator('#scene-follow').click();
 assert.equal(JSON.parse(await p.locator('#adder-scene').getAttribute('data-camera')).follow,true);
 await p.locator('#step').click();
 const pos=JSON.parse(await p.locator('#adder-scene').getAttribute('data-control'));
 assert.deepEqual(JSON.parse(await p.locator('#adder-scene').getAttribute('data-camera')).target,pos.point);
 await p.locator('#all-models').click();assert.equal(await p.locator('#adder-scene').getAttribute('data-leaf-count'),'714');
 await p.locator('#top-3d').click();assert.equal(JSON.parse(await p.locator('#adder-scene').getAttribute('data-camera')).top,true);
 await p.locator('#all-3d').click();await p.locator('#scene-overview').click();
 await p.locator('#reset').click();
 
 assert.equal(await p.locator('.mini i').count(),714);
 assert.equal(await p.locator('#sum').textContent(),'—');
 await p.locator('#a').selectOption('7');await p.locator('#b').selectOption('7');
 await p.locator('#step').click();assert.equal(await p.locator('#contacts').textContent(),'1');assert.equal(await p.locator('#sum').textContent(),'—');
 await p.locator('#hop').click();assert.equal(await p.locator('#hops').textContent(),'1');
 await p.locator('#finish').click();assert.equal(await p.locator('#sum').textContent(),'14');assert.equal(await p.locator('#result-bits').textContent(),'1110');
 await p.locator('#a').selectOption('0');await p.locator('#b').selectOption('0');await p.locator('#finish').click();assert.equal(await p.locator('#sum').textContent(),'0');
 await p.locator('#a').selectOption('1');await p.locator('#b').selectOption('7');await p.locator('#finish').click();assert.equal(await p.locator('#sum').textContent(),'8');
 await p.locator('#reset').click();await p.locator('.site').first().click();assert.equal(await p.locator('#follow').getAttribute('aria-pressed'),'false');
 await p.locator('#follow').click();assert.equal(await p.locator('#follow').getAttribute('aria-pressed'),'true');
 await p.locator('#ideal').click();assert.equal(await p.locator('.mini:visible').count(),0);await p.locator('#native').click();
 assert.equal(await p.locator('.mini:visible').count(),102);
 await p.locator('#room-3d').click();await p.waitForFunction(()=>document.querySelector('#room-canvas').dataset.geometryIds);
 assert.ok((await p.locator('#room-canvas').getAttribute('data-geometry-ids')).split('|').every(id=>id.startsWith('piece/')||/^route\/\d+\/lift-model$/.test(id)));
 assert.equal(await p.locator('#room-canvas').getAttribute('data-route-overlay'),'false');
 assert.deepEqual(errors,[]);
 console.log('PASS mobile: exact 102 switch / 714 primitive map; inputs 7+7,0+0,1+7, native step, carry, follow, unplaced geometry.');
}finally{await b.close();}
