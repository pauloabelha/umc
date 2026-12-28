// Freeze all observed failures. Replay exact incoming state alone to separate
// individual capture/transfer failure from stream interference.
import {readFileSync} from 'node:fs';
import {trial} from './test-entry-envelope.mjs';
const rows=readFileSync(new URL('../booklet/receipts/umc-m56-upstream-stream.jsonl',import.meta.url),'utf8').trim().split('\n').map(JSON.parse);
for(const r of rows)for(const [index,x] of r.records.entries())if(!x.pass){
 const {material,s,gap,tangent,normal,offset}=x;
 console.log(JSON.stringify({seed:r.seed,index,original:x,isolation:trial({material,s,gap,tangent,normal,offset})}));
}
