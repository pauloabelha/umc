import {readFileSync} from 'node:fs';
const rows=JSON.parse(readFileSync(process.argv[2],'utf8'));
for(const r of rows){
  const safe = r.b ? r.b.velocity[2]>0&&r.b.velocity[2]<=.10&&[0,1].every(i=>Math.abs(r.b.velocity[i])<=.025) : null;
  r.deadlinePass=r.pass;
  r.safeApproach=safe;
  r.pass=r.deadlinePass&&(r.cut?safe===null:safe===true);
}
console.log(JSON.stringify(rows,null,2));
