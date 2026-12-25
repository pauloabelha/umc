import {chromium as pw} from 'playwright';
import {pathToFileURL} from 'node:url';
import {resolve} from 'node:path';
import assert from 'node:assert/strict';
const b=await pw.launch({executablePath:process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE,headless:true,args:['--no-sandbox','--allow-file-access-from-files','--disable-webgl']});
try {
 const p=await b.newPage({viewport:{width:390,height:844},hasTouch:true,isMobile:true}),errs=[];
 p.on('pageerror',e=>errs.push(e.message));
 const url=process.env.CRYSTAL_TEST_URL??pathToFileURL(resolve('dist/research/vtech/lab/crystal.html')).href;
 await p.goto(url+'?view=room&follow=1');
 const room=p.locator('#roomview'),follow=p.locator('#follow-marble');
 await p.waitForFunction(()=>document.querySelector('#roomview').dataset.controlPosition);
 assert.equal(await follow.getAttribute('aria-pressed'),'true');
 assert.equal(await p.locator('#contact-play').getAttribute('aria-pressed'),'true');
 const seen=new Set();
 async function centered(){
   const x=JSON.parse(await room.getAttribute('data-control-position'));
   const cam=JSON.parse(await room.getAttribute('data-camera'));
   assert.equal(cam.following,true);
   assert.deepEqual(cam.target,x.world);
   assert.equal(x.site,Number((await p.locator('#site').textContent()).replaceAll(',','')));
   assert.ok(Math.abs(x.screen[0]-x.viewport[0]/2)<.001);
   assert.ok(Math.abs(x.screen[1]-x.viewport[1]/2)<.001);
   seen.add(x.site+':'+x.id);
 }
 await centered();
 const modelIds=await room.getAttribute('data-geometry-ids');
 assert.ok(modelIds.split('|').every(id=>id.startsWith('piece/')||/^route\/\d+\/lift-model$/.test(id)));
 assert.equal(await room.getAttribute('data-route-overlay'),'false');
 assert.ok(Number(await room.getAttribute('data-unbuilt-segment-count'))>200);
 await p.locator('#routing-sketch').check();
 assert.equal(await room.getAttribute('data-route-overlay'),'true');
 assert.equal(await room.getAttribute('data-geometry-ids'),modelIds);
 await p.locator('#routing-sketch').uncheck();
 assert.equal(await room.getAttribute('data-route-overlay'),'false');
 for(let i=0;i<8;i++){await p.locator('#step').click();await centered();}
 assert.equal(await p.locator('#contacts').textContent(),'8');
 assert.ok(seen.size>=3);
 const snapshot=await room.getAttribute('data-camera');
 await p.locator('#room-cubes').click();await centered();
 assert.equal(await room.getAttribute('data-camera'),snapshot);
 await p.locator('#step').click();await centered();
 await p.locator('#room-sprites').click();await centered();
 await p.locator('#top').click();await centered();
 await p.locator('#three').click();await centered();
 await follow.click();assert.equal(await follow.getAttribute('aria-pressed'),'false');
 const stopped=JSON.parse(await room.getAttribute('data-camera')).target;
 await p.locator('#step').click();
 assert.deepEqual(JSON.parse(await room.getAttribute('data-camera')).target,stopped);
 await follow.click();await centered();
 await p.locator('#overview').click();assert.equal(await follow.getAttribute('aria-pressed'),'false');
 await p.locator('#lift-reference summary').click();
 await p.waitForFunction(()=>document.querySelector('#lift-view').dataset.stageCount==='2');
 await p.locator('#lift-n').selectOption('4');
 await p.waitForFunction(()=>document.querySelector('#lift-view').dataset.stageCount==='4');
 assert.match(await p.locator('#lift-info').textContent(),/4 actual modeled wheel instances/);
 assert.deepEqual(errs,[]);
 console.log('PASS camera centers live control under native contacts, tracks '+seen.size+' distinct positions, voxel/model/top toggles preserve target, pause/unfollow/overview work.');
} finally {await b.close();}
