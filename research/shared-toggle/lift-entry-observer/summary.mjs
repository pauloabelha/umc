import fs from 'node:fs';
import crypto from 'node:crypto';
const read=key=>JSON.parse(fs.readFileSync(process.argv[2]+'/'+key+'.json','utf8'));
const base=read('base'), cuts=read('cuts');
function classify(r){
 if(!r.readOnly.entry)return 'never-entered';
 if(r.readOnly.lost)return 'entered-then-lost';
 const {entry}=r.readOnly;
 return r.release && r.floor && r.out && entry.tick<r.release.tick &&
     r.release.tick<r.floor.tick && r.floor.tick<r.out.tick &&
     Math.abs(r.out.dx)<.025 && r.out.y>.120 && r.out.y<.150
       ?'supported-delivery':'entered-no-delivery';
}
const results={};
for(const [group,rows] of [['baseline',base],['stop-sensor',cuts]]){
 for(const x of rows){
  if(!x.lanes.length)continue;
  const condition=x.cut?'feed-sensor':String(x.first),k=[group,x.hz,condition].join('/');
  (results[k]??={});
  for(const r of x.records){
   const v=classify(r);
   results[k][v]=(results[k][v]??0)+1;
  }
 }
}
const hash=crypto.createHash('sha256').update(JSON.stringify(
 base.map(x=>({...x,records:x.records.map(({readOnly,...r})=>r)})),null,2)+'\n').digest('hex');
if(hash!=='6e92e003803dffcc02a010d1998d8cb871f6433634a268e17357928825c9e8b5')throw Error('baseline changed '+hash);
console.log(JSON.stringify({hash,results,stopControls:cuts.map(x=>({hz:x.hz,states:x.records.map(r=>r.readOnly)}))},null,2));
