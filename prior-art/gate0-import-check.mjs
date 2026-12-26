// Reproduce the typed importer on the actual bit CPU outputs.
// Usage: node gate0-import-check.mjs path/to/research/vtech/lab output-directory
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {pathToFileURL} from 'node:url';
import {mkdirSync,writeFileSync} from 'node:fs';
import {join,resolve} from 'node:path';
const lab=resolve(process.argv[2]), dir=resolve(process.argv[3]);
const {makeCPU}=await import(pathToFileURL(join(lab,'bit-cpu.mjs')));
mkdirSync(dir,{recursive:true});
const sl={inputCount:2,outputCount:3,stateCount:2,
 rows:[{inlet:0,old:0,outlet:0,new:1},{inlet:0,old:1,outlet:1,new:0},
       {inlet:1,old:0,outlet:2,new:1},{inlet:1,old:1,outlet:2,new:0}]};
const asPosition=v=>v>=0?{inlet:{site:Math.floor(v/2),port:v%2}}:{exit:{port:v===-2?0:1}};
const typedBounds=(v,n)=>Number.isSafeInteger(v)&&(v===-2||v===-3||(v>=0&&v<2*n));
function balanced(n){
 assert.ok(n>0);
 if(n===1)return {n};
 const l=balanced(Math.floor(n/2)),r=balanced(n-l.n);
 return {n,l,r};
}
function enter(t,port){
 assert.ok(port>=0&&port<2*t.n);
 if(t.n===1)return {site:0,port};
 if(port<2*t.l.n)return enter(t.l,port);
 const a=enter(t.r,port-2*t.l.n);
 return {site:t.l.n+a.site,port:a.port};
}
function exit(t,s,p){
 assert.ok(s>=0&&s<t.n&&p>=0&&p<3);
 if(t.n===1)return p;
 if(s<t.l.n)return exit(t.l,s,p);
 return 3*t.l.n+exit(t.r,s-t.l.n,p);
}
const lower=(tree,w,s,p)=>{
 const k=exit(tree,s,p), srcSite=Math.floor(k/3),srcPort=k%3;
 const raw=w[3*srcSite+srcPort];
 assert.ok(typedBounds(raw,tree.n));
 // This root boundary map is a static table indexed by child output,
 // not a program that runs during a leaf's transition.
 if(raw<0)return raw;
 const a=enter(tree,raw);
 return 2*a.site+a.port;
};
const digest=a=>{const b=Buffer.alloc(a.length*4);for(let i=0;i<a.length;i++)b.writeInt32LE(a[i],i*4);return createHash('sha256').update(b).digest('hex');};
const checks=[];
for(const [dataBits,slots] of [[2,2],[4,4],[8,8],[32,128]]){
 const cpu=makeCPU({dataBits,slots,strategy:'shared-alu'}), n=cpu.initial.length;
 assert.equal(cpu.wire.length,3*n);
 assert.ok(cpu.initial.every(b=>b===0||b===1));
 assert.ok(cpu.entries.every(p=>p>=0&&p<2*n));
 const t=balanced(n),recovered=new Int32Array(cpu.wire.length);
 for(let s=0;s<n;s++)for(let p=0;p<3;p++)recovered[3*s+p]=lower(t,cpu.wire,s,p);
 assert.deepEqual(recovered,cpu.wire);
 for(let j=0;j<2*n;j++){
   const p=enter(t,j); assert.equal(2*p.site+p.port,j);
 }
 checks.push({dataBits,slots,sites:n,wires:recovered.length,entries:cpu.entries.length,leafInlets:2*n,sha256Int32LE:digest(recovered)});
 // JSON certificate for small graph, kernel-checkable by the existing term importer.
 if(dataBits===2)writeFileSync(join(dir,'gate0-cpu136.json'),JSON.stringify({circuit:{exitCount:2,sites:Array.from({length:n},(_,s)=>({component:sl,wires:Array.from(cpu.wire.slice(3*s,3*s+3),asPosition)}))},claims:[]})+'\n');
 if(dataBits===32)writeFileSync(join(dir,'gate0-full-compact.json'),JSON.stringify({siteCount:n,exitCount:2,wire:Array.from(cpu.wire),entries:cpu.entries})+'\n');
 // Bad negative terminal, dangling destination and absent connection are rejected.
 for(const bad of [-1,-4,2*n])assert.throws(()=>lower(t,Int32Array.from(cpu.wire, (v,i)=>i===0?bad:v),0,0));
}
console.log(JSON.stringify(checks,null,2));
