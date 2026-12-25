import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const graph=JSON.parse(readFileSync(process.argv[2],'utf8')),layout=JSON.parse(readFileSync(process.argv[3],'utf8')),result=process.argv[4];
function walk(pc,cur,field,word,n=4){
 const readers=[];
 for(let k=0;k<n;k++){
  assert.equal((cur-3)%2,0);const base=(cur-3)/2,bit=Boolean((word>>k)&1);
  assert.ok(layout.rom.some(x=>x.pc===pc&&x.field===field&&x.k===k&&x.site===base));
  readers.push({base,bit});cur=graph.wire[3*(base+(bit?2:3))];
 }
 return {target:cur,readers};
}
const fetches=[],jumps=[];
for(let pc=0;pc<16;pc++){
 for(let op=0;op<16;op++)fetches.push({pc,op,...walk(pc,graph.entries[pc],'op',op)});
 const j=walk(pc,graph.entries[pc],'op',1);
 for(let target=0;target<16;target++){
  const t=walk(pc,j.target,'arg',target);assert.equal(t.target,graph.entries[target]);
  jumps.push({pc,target,readers:[...j.readers,...t.readers]});
 }
}
writeFileSync(result+'/fetch-paths.json',JSON.stringify(fetches));writeFileSync(result+'/jump-paths.json',JSON.stringify(jumps));
