import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {resolve,dirname,join} from 'node:path';
import {appendMarbly8RAM} from '../gate1-marbly8-ram/append-ram.mjs';
const [{Builder,crossSL},reg,exported]=await Promise.all([
 import(pathToFileURL(resolve(process.argv[2]))),JSON.parse(readFileSync(process.argv[3],'utf8')),JSON.parse(readFileSync(process.argv[4],'utf8')).at(0)]);
const g=new Builder(),term=o=>-2-o,FAULT=term(99),loadDone=term(0),storeDone=term(1),setDone=(d,v)=>term(2+2*d+v);
function link(src,d){for(const p of src)g.connect(p,d)}
// Exactly one actual 16-site cell per B digit, shared by all physical callers.
const B=[];
for(let i=0;i<8;i++){
 const base=g.bits.length,out=[[],[],[],[]];
 for(let j=0;j<16;j++)g.part('B.'+i+'.'+j,reg.ready0[j]);
 for(let j=0;j<16;j++)for(let p=0;p<3;p++){
  let v=reg.routes[j][p];if(v<32)g.connect([base+j,p],2*base+v);else out[v-32].push([base+j,p]);
 }
 B.push({base,out,entries:reg.entries.map(v=>2*base+v)});
}
function mux(name,callees,returnPorts){
 let count=callees.length,bank=returnPorts.map((_,v)=>Array.from({length:count},(_,j)=>{
  let [scan,blind]=g.pair(name+'.'+v+'.'+j,0),channels=[blind],n=returnPorts.length===1?2:3;
  while(channels.length<n)channels.push(...g.duplicate(name+'.marker',channels.shift()));
  return{scan,set:channels[0],restore:channels[1],clear:channels[2]};
 }));
 let entries=bank[0].map(x=>x.set.input);
 for(let j=0;j<count;j++)for(let v=0;v<bank.length;v++)g.link(bank[v][j].set,v+1<bank.length?bank[v+1][j].set.input:callees[j]);
 returnPorts.forEach((ports,v)=>{
  link(ports,bank[v][0].scan.input);
  for(let j=0;j<count;j++){
   let t=bank[v][j];g.connect(t.scan.outputs[0],t.restore.input);g.link(t.restore,j+1<count?bank[v][j+1].scan.input:FAULT);
   if(bank.length===2)g.connect(t.scan.outputs[1],bank[1-v][j].clear.input);
  }
 });
 const finish=(v,j,d)=>bank.length===2?g.link(bank[1-v][j].clear,d):g.connect(bank[v][j].scan.outputs[1],d);
 return{entries,finish};
}
const readMux=[],writeMux=[];
for(let i=0;i<8;i++){
 let b=B[i],r=mux('READ.'+i,[b.entries[0],b.entries[0]],[b.out[0],b.out[1]]);
 r.finish(0,0,term(10+4*i));r.finish(1,0,term(11+4*i));readMux.push(r);
 writeMux.push([0,1].map(v=>{let m=mux('WRITE.'+i+'.'+v,[b.entries[1+v],b.entries[1+v]],[b.out[2+v]]);m.finish(0,0,term(12+4*i+v));return m}));
}
const ram=appendMarbly8RAM(g,reg,{
 read(i,r0,r1){let m=readMux[i];m.finish(0,1,r0);m.finish(1,1,r1);return m.entries[1]},
 write(i,v,ret){let m=writeMux[i][v];m.finish(0,1,ret);return m.entries[1]},
 loadDone,storeDone,setDone
},{address:exported.address,memory:exported.memory});
const wire=Int32Array.from(g.wires.flat());assert.ok(wire.every(v=>v!==-1));
assert.equal(ram.sites,7808);assert.equal(ram.registerCells,488);
const oldExterior=32*488;
function relocate(p){
 if(p<0)return p;
 if(p<oldExterior)return 2*ram.base+p;
 let i=Math.floor((p-oldExterior)/32),op=reg.entries.indexOf((p-oldExterior)%32);
 assert.ok(op>=0);
 return op===0?ram.readEntries[i]:ram.writeEntries[i][op-1];
}
assert.deepEqual(Array.from(wire.slice(ram.base*3,(ram.base+ram.sites)*3)),exported.wire.slice(0,ram.sites*3).map(relocate));
assert.deepEqual([ram.loadEntry,ram.storeEntry,...ram.setEntries.flat()],exported.entries.map(relocate));
assert.deepEqual(g.bits.slice(ram.base,ram.base+ram.sites),exported.initial.slice(0,ram.sites));
console.log('PASS exact standalone Lean RAM wires restricted to its 488 cells, actual B callback substitution; all 23,424 destinations and ten entries');
const bit=(x,i)=>(x>>>i)&1;
function getWord(bt,sites){return sites.reduce((n,r,i)=>n+bt[r]*2**i,0)}
function verifyCell(bt,r){assert.deepEqual(Array.from(bt.slice(r,r+16)),bt[r]?reg.ready1:reg.ready0)}
function run(bt,p){let n=0,contacts=0;while(p>=0&&n<1e6){let e=crossSL(wire,bt,p);p=e.next;n++;contacts+=e.entrance==='L'?12:2}
 assert.ok(p<0);assert.equal(contacts,7*n);return{p,n}}
let tests=0,minL=Infinity,maxL=0,minS=Infinity,maxS=0;
let bt=Uint8Array.from(g.bits),memory=exported.memory.slice(),address=exported.address;
const markerStart=16*8,markerEnd=ram.base;
for(let j=0;j<256;j++){
 const word=(j*73+19)&255,nextAddr=(j*7+3)&15;
 // CPU writes B through its actual distinct caller entries - not host mutation.
 for(let i=0;i<8;i++){const v=bit(word,i),r=run(bt,writeMux[i][v].entries[0]);assert.equal(r.p,term(12+4*i+v));tests++}
 // Same retained RAM, explicit address writes.
 for(let d=0;d<4;d++){
  const v=bit(nextAddr,3-d),r=run(bt,ram.setEntries[d][v]);assert.equal(r.p,setDone(d,v));
  assert.equal(r.n,24*2**d*(v===bit(address,3-d)?8:18));tests++;
 }
 address=nextAddr;
 let prior=memory[address],h=Array.from({length:8},(_,i)=>bit(prior,i)!==bit(word,i)?1:0).reduce((a,b)=>a+b,0);
 let r=run(bt,ram.storeEntry);assert.equal(r.p,storeDone);assert.equal(r.n,832+10*h);memory[address]=word;tests++;minS=Math.min(minS,r.n);maxS=Math.max(maxS,r.n);
 // CPU rewrites same real B, then LOAD must overwrite those same cells.
 for(let i=0;i<8;i++){const v=bit(word^255,i),r=run(bt,writeMux[i][v].entries[0]);assert.equal(r.p,term(12+4*i+v));tests++}
 r=run(bt,ram.loadEntry);assert.equal(r.p,loadDone);assert.equal(r.n,672+80);tests++;minL=Math.min(minL,r.n);maxL=Math.max(maxL,r.n);
 for(let i=0;i<8;i++){const r=run(bt,readMux[i].entries[0]);assert.equal(r.p,term(10+4*i+bit(word,i)));tests++}
 assert.equal(getWord(bt,B.map(b=>b.base)),word);assert.deepEqual(ram.memoryBitSites.map(s=>getWord(bt,s)),memory);
 for(let i=0;i<ram.addressBitSites.length;i++){let d=Math.floor(Math.log2(i%15+1));assert.equal(bt[ram.addressBitSites[i]],bit(address,3-d))}
 for(let i=0;i<8;i++)verifyCell(bt,B[i].base);for(let r of ram.rs)verifyCell(bt,r);
 assert.deepEqual(Array.from(bt.slice(markerStart,markerEnd)),g.bits.slice(markerStart,markerEnd));
}
console.log(JSON.stringify({totalSites:g.bits.length,ramSites:ram.sites,physicalBCells:8,callerMarkerSites:markerEnd-markerStart,tests,loadVisits:[minL,maxL],storeVisits:[minS,maxS]}));

// Native conditional seven-site model: independent schedules and no debt reset.
const {roomTravel,parked,roomTick,roomCollect,randomOrder,compareCrossing,equalBits}=
 await import(pathToFileURL(join(dirname(resolve(process.argv[2])),'one-barrel-net.mjs')));
let nativeCalls=0,nativeVisits=0,contacts=0;
for(let schedule=0;schedule<10;schedule++){
 let bits=Uint8Array.from(g.bits),ideal=bits.slice(),stages=new Uint8Array(bits.length),pending=new Set(),debt=0;
 const rand=randomOrder(schedule+1),stage=(j,x)=>{debt+=x-stages[j];stages[j]=x;if(x)pending.add(j);else pending.delete(j)};
 if(schedule%2)for(let j=0;j<bits.length;j++)stage(j,j%3);
 const invoke=(p)=>{
  let q=p,n=0,c=0,charge=0,start=debt;
  while(p>=0){
   const e=crossSL(wire,ideal,q);q=e.next;
   let idle=schedule%3===0?0:schedule%3===1?2:Math.floor(rand()*3);
   while(idle--&&pending.size){let j=pending.values().next().value,r=roomCollect(roomTick(parked(bits[j],stages[j]),true).room);assert.equal(r.bit,bits[j]);stage(j,r.stage);c++;}
   let j=p>>1,line=p&1,old=bits[j],s=roomTravel(line,old,stages[j],()=>schedule%3===0?false:schedule%3===1?true:rand()<.5);
   let next=wire[3*j+s.channel];bits[j]=s.bit;stage(j,s.stage);c+=s.n;charge+=line?12:2;n++;
   compareCrossing(e,{site:j,entrance:line?'L':'S',old,out:s.channel,next,bit:s.bit});p=next;
  }
  assert.equal(p,q);assert.ok(equalBits(bits,ideal));assert.equal(c+debt,charge+start);assert.equal(charge,7*n);
  nativeCalls++;nativeVisits+=n;contacts+=c;return p;
 };
 // Actual shared CPU writes, address install, STORE, CPU reset via writes, LOAD, READ.
 const word=(0x5a+schedule*11)&255,address=(schedule*3)&15;
 for(let i=0;i<8;i++){const v=bit(word,i);assert.equal(invoke(writeMux[i][v].entries[0]),term(12+4*i+v));}
 for(let d=0;d<4;d++){const v=bit(address,3-d);assert.equal(invoke(ram.setEntries[d][v]),setDone(d,v))}
 assert.equal(invoke(ram.storeEntry),storeDone);
 for(let i=0;i<8;i++){const v=1-bit(word,i);assert.equal(invoke(writeMux[i][v].entries[0]),term(12+4*i+v));}
 assert.equal(invoke(ram.loadEntry),loadDone);
 for(let i=0;i<8;i++)assert.equal(invoke(readMux[i].entries[0]),term(10+4*i+bit(word,i)));
 assert.equal(getWord(bits,B.map(b=>b.base)),word);assert.equal(getWord(bits,ram.memoryBitSites[address]),word);
}
console.log(JSON.stringify({nativeSchedules:10,nativeCalls,nativeVisits,contacts,scope:'conditional one-barrel discrete events, not physical collision'}));

if(process.argv[5]){
 const directory=resolve(process.argv[5]),encode=Array.from(wire);
 const metadata={siteCount:g.bits.length,exitCount:100,wire:encode,ramBase:ram.base,
   Bsites:B.map(b=>b.base),readEntries:ram.readEntries,writeEntries:ram.writeEntries.flat(),
   entries:[ram.loadEntry,ram.storeEntry,...ram.setEntries.flat()],
   initial:g.bits};
 writeFileSync(join(directory,'shared-ram8.json'),JSON.stringify(metadata));
 for(let mode of ['load','store']){
  let initial=g.bits.slice(),expected=initial.slice(),a=exported.address;
  // Distinct initial values expose whole-word flow. Expected frame comes
  // from logical projection, not reading the simulated final state.
  const v=mode==='load'?exported.memory[a]:0;
  const target=mode==='load'?B.map(b=>b.base):ram.memoryBitSites[a];
  for(let i=0;i<8;i++)expected.splice(target[i],16,...(bit(v,i)?reg.ready1:reg.ready0));
  let z=Uint8Array.from(initial),p=mode==='load'?ram.loadEntry:ram.storeEntry,start=p,events=[];
  while(p>=0){const e=crossSL(wire,z,p);events.push({site:e.site,inlet:e.entrance==='L'?1:0,old:e.old,outlet:e.out,new:e.bit,next:e.next});p=e.next;}
  assert.deepEqual(Array.from(z),expected);assert.equal(p,mode==='load'?loadDone:storeDone);
  const receipt={start,initial,events,finish:p,expected,mode:mode==='load'?0:1};
  writeFileSync(join(directory,mode+'-receipt.json'),JSON.stringify(receipt));
  const bad={...receipt,events:receipt.events.slice(1)};
  writeFileSync(join(directory,mode+'-reject.json'),JSON.stringify(bad));
 }
}
const output=resolve(process.argv[6]??'.');
let readyU=Uint8Array.from(g.bits),readyMem=exported.memory.slice();
function receipt(mode,a,b){
 const start=mode===0?ram.loadEntry:ram.storeEntry,init=Array.from(readyU),expected=init.slice();
 const target=mode===0?B.map(b=>b.base):ram.memoryBitSites[a],source=mode===0?readyMem[a]:b;
 for(let i=0;i<8;i++)expected.splice(target[i],16,...(bit(source,i)?reg.ready1:reg.ready0));
 let p=start,events=[];
 while(p>=0){const e=crossSL(wire,readyU,p);events.push({site:e.site,inlet:e.entrance==='L'?1:0,old:e.old,outlet:e.out,new:e.bit,next:e.next});p=e.next;}
 assert.deepEqual(Array.from(readyU),expected);assert.equal(p,mode===0?loadDone:storeDone);
 return{start,initial:init,events,finish:p,expected,mode}
}
for(let a of [0,7,15]){
 let b=0xa5^a;
 for(let i=0;i<8;i++)run(readyU,writeMux[i][bit(b,i)].entries[0]);
 for(let d=0;d<4;d++)run(readyU,ram.setEntries[d][bit(a,3-d)]);
 let s=receipt(1,a,b);readyMem[a]=b;
 for(let i=0;i<8;i++)run(readyU,writeMux[i][1-bit(b,i)].entries[0]);
 let l=receipt(0,a,b^255);
 writeFileSync(join(output,'ready-store-'+a+'.json'),JSON.stringify(s));
 writeFileSync(join(output,'ready-load-'+a+'.json'),JSON.stringify(l));
 if(a===7){let bad={...l,initial:l.initial.slice()};bad.initial[ram.addressBitSites.at(-1)]^=1;writeFileSync(join(output,'ready-bad.json'),JSON.stringify(bad));}
}
