import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const graph=JSON.parse(readFileSync(process.argv[2],'utf8')),layout=JSON.parse(readFileSync(process.argv[3],'utf8'));
const paths=graph.entries.map((entry,pc)=>{
 let cur=entry;const sites=[];
 for(let k=0;k<4;k++){
  assert.equal((cur-3)%2,0);const base=(cur-3)/2;
  assert.ok(layout.rom.some(x=>x.pc===pc&&x.field==='op'&&x.k===k&&x.site===base));sites.push(base);
  cur=graph.wire[3*(base+3)];
 }
 assert.equal(cur,-2);
 const [a,b,c,d]=sites;return {pc,a,b,c,d};
});
writeFileSync(process.argv[4],JSON.stringify(paths));
