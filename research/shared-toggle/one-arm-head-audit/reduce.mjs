import fs from 'node:fs';
import crypto from 'node:crypto';
const paths=['1920-0','1920-1','960-0','960-1'];
const root=new URL('.',import.meta.url);
const original=JSON.parse(fs.readFileSync(new URL('research/shared-toggle/one-arm/summary.json',root)));
let head=-Infinity, low=Infinity, maxSpeed=0,maxSpin=0,n=0,groups={},witness=null;
const stripped=[];
for (const name of paths) {
  const file=fs.readFileSync(new URL(name+'.jsonl',root),'utf8').trimEnd().split('\n');
  if(file.length!==(name.endsWith('-0')?17:16))throw Error('incomplete '+name);
  for (const line of file) {
    const row=JSON.parse(line);
    for (const call of row.calls) {
      for (let i=0;i<call.hits.length;i++) {
        const hit=call.hits[i];
        for(const out of hit.outs) {
          const data=out.energy; delete out.energy;
          if(!data)continue;
          if(row.cut || hit.inlet!=='ZB' || call.hits[i+1]?.inlet!=='YB' || out.name!=='long')throw Error('unexpected wire');
          n++; groups[name]=(groups[name]??0)+1;
          for(const [y,v,w] of data) {
            const speed=Math.hypot(...v), spin=Math.hypot(...w);
            const h=y+(speed**2+(.011*spin)**2)/(2*9.81);
            maxSpeed=Math.max(maxSpeed,speed);maxSpin=Math.max(maxSpin,spin);
            low=Math.min(low,h);
            if(h>head){head=h;witness={rate:row.hz,startBit:row.bit,word:row.word,itsCall:call.label,xVelocity:v[0],y,spin,w};}
          }
        }
      }
    }
    stripped.push(JSON.stringify(row));
  }
}
const bytes=stripped.join('\n')+'\n';
const trace=crypto.createHash('sha256').update(bytes).digest('hex');
if(trace!==original.sha256)throw Error('trace is not the original: '+trace);
if(n===0)throw Error('empty data');
fs.writeFileSync(new URL('baseline.jsonl',root),bytes);
console.log(JSON.stringify({source:'53ec1d0f4a8a1c135e747de489665cd0bcb5f59b',trace,n,groups,minHeadM:low,maxHeadM:head,targetComM:.26,minExternalHeadM:.26-head,maxSpeed,maxSpin,witness},null,2));
