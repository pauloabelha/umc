import assert from 'node:assert/strict';
import {chromium} from 'playwright';
const b=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE,args:['--no-sandbox','--disable-dev-shm-usage']});
for(const width of [390,1440]){
 const p=await b.newPage({viewport:{width,height:width===390?844:1000}});const errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto('http://127.0.0.1:4294/research/vtech/lab/tic-tac-toe.html');
 assert.equal(await p.locator('.site').count(),558);await p.locator('#speed').selectOption('64');
 async function move(i,expected){await p.locator('.square').nth(i).click();await p.waitForFunction(()=>window.__marbleGame.game.cursor===null);assert.equal(await p.locator('#status').innerText(),expected);}
 await p.locator('#speed').selectOption('1');await p.locator('.square').nth(0).click();assert.equal(await p.locator('.square:disabled').count(),9);await p.locator('#speed').selectOption('64');await p.waitForFunction(()=>window.__marbleGame.game.cursor===null);assert.equal(await p.locator('#status').innerText(),'O to move · marble waiting');await move(0,'Occupied square. O still to move.');await move(3,'X to move · marble waiting');await move(1,'O to move · marble waiting');await move(4,'X to move · marble waiting');await move(2,'X wins. Marble halted.');
 assert.equal(await p.locator('.square:disabled').count(),9);await p.screenshot({path:'/tmp/vtech-game-'+width+'.png',fullPage:true});
 await p.locator('#reset').click();assert.equal(await p.locator('#status').innerText(),'X to move · marble waiting');assert.deepEqual(errors,[]);
 console.log(width,'PASS one-tap input, busy lock, illegal move, win, halt, reset');await p.close();
}await b.close();
