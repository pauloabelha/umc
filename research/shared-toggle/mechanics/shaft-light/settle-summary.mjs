import fs from 'node:fs';import zlib from 'node:zlib';
const base=JSON.parse(fs.readFileSync('runs.json')).filter(r=>r.light&&r.extractorActive);
const expanded=JSON.parse(zlib.gunzipSync(fs.readFileSync('settling-traces.json.gz')));
const rows=expanded.map(({trace,...r},j)=>{
 if(JSON.stringify(base[j])!==JSON.stringify(r)) throw Error('Changed trajectory outcomes');
 let suffix=trace.length;
 for(let i=trace.length-1;i>=0;i--){
  const [signedAngle,omega,stillTouching]=trace[i];
  if(signedAngle>.60&&omega<.10&&!stillTouching)suffix=i;else break;
 }
 const at=suffix<trace.length?(suffix+1)/r.hz:null;
 const lag=at!==null&&r.release!==null?at-r.release:null;
 return {hz:r.hz,near:r.near,offset:r.offset,release:r.release,lastWriterTouch:r.lastWriterTouch,settledThroughCutoffAt:at,releaseToSettledThroughCutoff:lag,holdsForAtLeast250ms:at!==null&&trace.length/r.hz-at>=.25};
});
console.log(JSON.stringify(rows,null,2));
