import fs from 'node:fs';
import crypto from 'node:crypto';
const groups = ['1920-0','1920-1','960-0','960-1'];
const hash = crypto.createHash('sha256');
for (const group of groups) {
  for (const line of fs.readFileSync(process.argv[2]+'/'+group+'.jsonl','utf8').trimEnd().split('\n')) {
    const r=JSON.parse(line);
    for (const c of r.calls) for (const h of c.hits) for (const o of h.outs) delete o.energy;
    hash.update(JSON.stringify(r)+'\n');
  }
}
console.log(hash.digest('hex'));
