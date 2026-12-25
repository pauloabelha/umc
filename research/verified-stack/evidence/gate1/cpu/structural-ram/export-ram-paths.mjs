import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const [c,l,g,f,out]=process.argv.slice(2);
const json=p=>JSON.parse(readFileSync(p,'utf8'));
const d=json(c),layout=json(l),groups=json(g),fetch=json(f);
const group=name=>groups.find(g=>g.name===name);
const result=[];
for(let pc=0;pc<16;pc++)for(let op=10;op<=11;op++)for(let arg=0;arg<16;arg++){
 const start=fetch[pc*16+op].target;let cur=start;const stages=[];
 for(let k=0;k<4;k++){
  const bit=Boolean((arg>>k)&1),base=(cur-3)/2;
  assert.ok(Number.isInteger(base)&&layout.rom.some(x=>x.pc===pc&&x.k===k&&x.field==='arg'&&x.site===base));
  const enter=d.wire[3*(base+(bit?2:3))],g=group('SET'+(3-k)+Number(bit));
  const caller=g.callers.find(x=>x.entry===enter);assert.ok(caller);
  stages.push({reader:{base,bit},caller:caller.index});cur=caller.next[0];
 }
 const last=group(op===10?'LOAD':'STORE').callers.find(x=>x.entry===cur);assert.ok(last);
 assert.equal(last.next[0],pc===15?-3:d.entries[pc+1]);
 result.push({pc,op,arg,start,stages,finalCaller:last.index});
}
writeFileSync(out,JSON.stringify(result));console.log('Exported',result.length,'actual immutable RAM command paths');
