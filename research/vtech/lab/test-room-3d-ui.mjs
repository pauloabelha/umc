import {chromium as pw} from 'playwright';
import {pathToFileURL} from 'node:url';import {resolve} from 'node:path';
import assert from 'node:assert/strict';
const b=await pw.launch({executablePath:process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE,headless:true,args:['--no-sandbox','--allow-file-access-from-files','--disable-webgl']});
try{
 const p=await b.newPage({viewport:{width:390,height:844},hasTouch:true,isMobile:true});let errors=[];p.on('pageerror',e=>errors.push(e.message));
 const url=process.env.CRYSTAL_TEST_URL??pathToFileURL(resolve('dist/research/vtech/lab/crystal.html')).href;await p.goto(url+'?view=room');
 const room=p.locator('#roomview');await p.waitForFunction(()=>document.querySelector('#roomview').dataset.camera);
 const cam=async()=>JSON.parse(await room.getAttribute('data-camera'));
 const c0=await cam();await p.locator('#room-zoom-in').click();assert.ok((await cam()).zoom>c0.zoom);
 // browser input via CDP mobile touch events
 const cdp=await p.context().newCDPSession(p);const r=await room.boundingBox(),x=r.x+r.width*.5,y=r.y+r.height*.5;
 const z0=(await cam()).zoom;
 await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:x-30,y,id:1},{x:x+30,y,id:2}]});
 await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:x-55,y,id:1},{x:x+55,y,id:2}]});
 await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
 assert.ok((await cam()).zoom>z0,'pinch should enlarge viewport');
 const prev=await cam(),geometry=await room.getAttribute('data-geometry-ids');await p.locator('#room-cubes').click();assert.equal((await cam()).zoom,prev.zoom);assert.equal(await room.getAttribute('data-geometry-ids'),geometry);assert.ok(Number(await room.getAttribute('data-voxel-count'))>0);
 await p.locator('#room-sprites').click();assert.equal((await cam()).zoom,prev.zoom);assert.equal(await room.getAttribute('data-geometry-ids'),geometry);
 await p.locator('#focus-room').click();assert.equal((await cam()).focused,true);
 
 await p.locator('#overview').click();assert.equal((await cam()).zoom,1);
 await p.locator('#contact-play').click();await p.locator('#step').click();assert.equal(await p.locator('#contacts').textContent(),'1');assert.equal(await p.locator('#hops').textContent(),'0');
 await p.locator('#top').click();await p.locator('#three').click();assert.equal(await p.locator('#contacts').textContent(),'1');
 assert.deepEqual(errors,[]);assert.equal(await p.evaluate(()=>document.documentElement.scrollWidth>innerWidth),false);
 console.log('PASS 390px mobile: true 3D camera, pinch, zoom, focus, reset, cube/parts preserve camera and native contacts.');
}finally{await b.close();}
