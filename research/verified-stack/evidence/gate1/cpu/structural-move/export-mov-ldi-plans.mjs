// Usage: node export-mov-ldi-plans.mjs LAB_DIR CIRCUIT_JSON OUTPUT_DIR
// Instrument only a temporary copy of the pinned builder. Verify byte-exact
// physical wire/entry arrays before exporting any static metadata.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {pathToFileURL} from 'node:url';
const [labArg,graphArg,outArg]=process.argv.slice(2);
if(!labArg||!graphArg||!outArg)throw Error('Usage: LAB_DIR CIRCUIT_JSON OUTPUT_DIR');
const lab=path.resolve(labArg),out=path.resolve(outArg),tmp=fs.mkdtempSync(path.join(os.tmpdir(),'marbly8-projection-'));
fs.mkdirSync(out,{recursive:true});
const files=['sl-network.mjs','register-flag-logic.mjs','register-flag-word.mjs','append-ram.mjs'];
for(const f of files)fs.copyFileSync(path.join(lab,f),path.join(tmp,f));
let original=fs.readFileSync(path.join(lab,'marbly8.mjs'),'utf8');
const needle='return {sites:g.bits.length,wire,entries,names:g.names,initial:';
const replacement='return {debugGroups:Array.from(groups.values()).map(r=>({name:r.name,entry:r.entry,callers:r.callers,returnInputs:r.returnInputs,outs:r.outs})),debugNodes:nodes.map(a=>({...a,next:a.next?.map(x=>resolve(x))})),debugPC:pcRefs,debugRefs:REF,sites:g.bits.length,wire,entries,names:g.names,initial:';
assert.equal(original.split(needle).length,2,'Pinned builder instrumentation anchor');
fs.writeFileSync(path.join(tmp,'projected-builder.mjs'),original.replace(needle,replacement));
const {makeMarbly8}=await import(pathToFileURL(path.join(tmp,'projected-builder.mjs')));
const {buildFlagLogic}=await import(pathToFileURL(path.join(tmp,'register-flag-logic.mjs')));
const {appendMarbly8RAM}=await import(pathToFileURL(path.join(tmp,'append-ram.mjs')));
const reg=JSON.parse(fs.readFileSync(path.join(lab,'register-cell.json'),'utf8'));
const c=makeMarbly8(reg,{appendRAM:appendMarbly8RAM});
const literal=JSON.parse(fs.readFileSync(graphArg,'utf8'));
assert.equal(c.sites,literal.siteCount);
assert.deepEqual(Array.from(c.wire),literal.wire);
assert.deepEqual(c.entries,literal.entries);
const byEntry=new Map(c.debugNodes.filter(a=>a.entry!==undefined).map(a=>[a.entry,a]));
const groups=new Map(c.debugGroups.map(a=>[a.name,a]));
const groupInfo=n=>{
 const a=groups.get(n),N=a.callers.length;
 const bases=[0,1].slice(0,a.returnInputs.length).map(v=>c.names.indexOf(n+'.bank'+v+'.caller0.A'));
 assert.ok(bases.every(b=>b>=0));
 return {name:n,n:N,bases,entry:a.entry,outputs:a.returnInputs,callers:a.callers.map((id,i)=>({i,entry:c.debugNodes[id].entry,next:c.debugNodes[id].next}))};
};
const flag=buildFlagLogic(reg);
function dataProjection(base,localRoutes){
 const n=localRoutes.length,exits=[];
 for(let i=0;i<n;i++)for(let j=0;j<3;j++){
  const local=localRoutes[i][j],actual=c.wire[3*(base+i)+j];
  if(local<2*n)assert.equal(actual,2*base+local);
  else{const k=local-2*n;if(exits[k]!==undefined)assert.equal(exits[k],actual);else exits[k]=actual;}
 }
 return exits.map(x=>x??-3);
}
function regGroup(n){
 const g=groupInfo(n),m=n.match(/^([ABCD])([0-7])(R|W0|W1)$/);if(!m)return g;
 const [,r,d,op]=m,i=Number(d),isALU=r==='A'||r==='B';
 const localBase=isALU?c.regBases.A[i]:c.regBases[r][i],routes=isALU?flag.routes:reg.routes;
 const baseCode=(isALU?(r==='B'?3:0):0)+(op==='R'?0:op==='W0'?1:2);
 const entry=(isALU?flag.entries:reg.entries)[baseCode];
 assert.equal(g.entry,2*localBase+entry);
 const exits=dataProjection(localBase,routes);
 return {...g,dataBase:localBase,dataExits:exits,localEntry:entry,localType:isALU?'flag':'reg',register:r,digit:i,op};
}
const all=c.debugGroups.filter(x=>x.callers.length>0).map(x=>regGroup(x.name));
fs.writeFileSync(path.join(out,'groups.json'),JSON.stringify(all));
console.log('verified exact CPU graph and groups',all.length);
const regs=all.filter(g=>g.register!==undefined);
const groupIndex=new Map(regs.map((g,i)=>[g.name,i]));
function decoded(pc,opcode){
 let cur=c.entries[pc];
 for(let k=0;k<4;k++){const r=byEntry.get(cur);assert.ok(r.type==='rom'&&r.k===k&&r.field==='op');cur=r.next[(opcode>>k)&1];}
 return cur;
}
const moveOps=[[2,'C','B'],[4,'A','C'],[12,'B','C'],[13,'C','A'],[15,'D','B']];
const loadOps=[[7,'D'],[8,'B'],[9,'A']];
function callMeta(entry,name){
 const a=byEntry.get(entry);assert.ok(a.type==='call'&&a.name===name);
 const g=groupIndex.get(name),i=regs[g].callers.findIndex(x=>x.entry===entry);assert.ok(i>=0);
 return {group:g,caller:i,next:a.next};
}
function compiledBody(pc,op,dst,src){
 let cur=decoded(pc,op),start=cur;
 const bits=[];
 for(let k=0;k<8;k++){
  let choices,readGroup=0,readCaller=0,readerBase=0;
  if(src!==undefined){
    const r=callMeta(cur,src+k+'R');
    choices=r.next;readGroup=r.group;readCaller=r.caller;
  }else{
    const n=byEntry.get(cur);assert.ok(n.type==='rom'&&n.field==='arg'&&n.pc===pc&&n.k===k);
    choices=n.next;readerBase=(cur-3)/2;
    assert.ok(c.rom.some(r=>r.pc===pc&&r.field==='arg'&&r.k===k&&r.site===readerBase));
  }
  const wr0=callMeta(choices[0],dst+k+'W0'),wr1=callMeta(choices[1],dst+k+'W1');
  assert.equal(wr0.next[0],wr1.next[0]);
  bits.push({start:cur,finish:wr0.next[0],readGroup,readCaller,readerBase,write0:wr0.group,caller0:wr0.caller,write1:wr1.group,caller1:wr1.caller});
  cur=wr0.next[0];
 }
 assert.equal(cur,pc===15?-3:c.entries[pc+1]);
 return {pc,op,start,finish:cur,bits};
}
const plans=[];
for(let pc=0;pc<16;pc++){
 for(const [op,dst,src] of moveOps)plans.push(compiledBody(pc,op,dst,src));
 for(const [op,dst] of loadOps)plans.push(compiledBody(pc,op,dst));
}
fs.writeFileSync(path.join(out,'register-groups.json'),JSON.stringify(regs));
fs.writeFileSync(path.join(out,'mov-ldi-plans.json'),JSON.stringify(plans));
console.log('MOV/LDI static plans:',plans.length,'bit stages:',plans.flatMap(p=>p.bits).length);

fs.rmSync(tmp,{recursive:true,force:true});
