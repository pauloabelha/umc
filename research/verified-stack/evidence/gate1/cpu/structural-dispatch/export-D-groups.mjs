import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const graph=JSON.parse(readFileSync(process.argv[2],'utf8')),layout=JSON.parse(readFileSync(process.argv[3],'utf8')),
 groups=JSON.parse(readFileSync(process.argv[4],'utf8')),fetch=JSON.parse(readFileSync(process.argv[5],'utf8')),out=process.argv[6];
const byName=Object.fromEntries(groups.map(g=>[g.name,g]));
const readGroups=Array.from({length:8},(_,k)=>{
 const g=byName['D'+k+'R'],w0=byName['D'+k+'W0'],w1=byName['D'+k+'W1'];
 return {dataBase:layout.regBases.D[k],bankBase:g.banks[0][0].base,count:g.callers.length,
  result0:g.callers.map(c=>c.next[0]),result1:g.callers.map(c=>c.next[1]),dataExits:[...g.returnInputs,...w0.returnInputs,...w1.returnInputs]};
});
const branches=[];
function walk(pc,cur,target){
 const readers=[];
 for(let k=0;k<4;k++){
  assert.equal((cur-3)%2,0);const base=(cur-3)/2,bit=Boolean((target>>k)&1);
  assert.ok(layout.rom.some(x=>x.pc===pc&&x.field==='arg'&&x.k===k&&x.site===base));
  readers.push({base,bit});cur=graph.wire[3*(base+(bit?2:3))];
 }
 assert.equal(cur,graph.entries[target]);return readers;
}
for(let pc=0;pc<16;pc++){
 const f=fetch[16*pc+6],calls=[],argPaths=[];let cur=f.target,yes;
 for(let k=0;k<8;k++){
  const g=byName['D'+k+'R'],c=g.callers.find(c=>c.entry===cur);assert.ok(c);
  calls.push(c.index);cur=c.next[0];
  if(k===0)yes=c.next[1];else assert.equal(yes,c.next[1]);
 }
 assert.equal(cur,pc===15?-3:graph.entries[pc+1]);
 for(let i=0;i<16;i++)argPaths.push(walk(pc,yes,i));
 branches.push({pc,fetch:f,callers:calls,yes,no:cur,argPaths});
}
writeFileSync(out+'/D-groups.json',JSON.stringify(readGroups));writeFileSync(out+'/branches.json',JSON.stringify(branches));
