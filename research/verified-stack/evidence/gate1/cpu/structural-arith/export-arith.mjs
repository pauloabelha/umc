// Usage: node export-arith.mjs LAB_DIR CIRCUIT_JSON CALLERS_JSON FETCH_JSON OUTPUT
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {pathToFileURL} from 'node:url';
const [lab,circuit,callers,fetch,dest]=process.argv.slice(2);
if(!dest)throw Error('Usage: LAB_DIR CIRCUIT_JSON CALLERS_JSON FETCH_JSON OUTPUT');
const read=p=>JSON.parse(fs.readFileSync(p,'utf8'));
const actual=read(circuit), groups=read(callers), decoder=read(fetch);
const {buildFlagWord}=await import(pathToFileURL(path.resolve(lab,'register-flag-word.mjs')));
const aw=buildFlagWord(8,read(path.join(lab,'register-cell.json')));
const out=Array(80).fill(-3),seen=new Set();let inner=0;
aw.wire.forEach((p,i)=>{if(p>=0){assert.equal(p,actual.wire[i]);inner++}else{const e=-2-p;assert.ok(e>=0&&e<80);if(seen.has(e))assert.equal(out[e],actual.wire[i]);else out[e]=actual.wire[i];seen.add(e)}});
function project(name,opcode){
 const gr=groups.find(a=>a.name===name);
 assert.equal(gr.callers.length,16);
 const bases=gr.banks.map(b=>b[0].base);assert.equal(bases[1]-bases[0],96);
 const paths=Array.from({length:16},(_,pc)=>{
  const f=decoder[16*pc+opcode];assert.equal(f.pc,pc);assert.equal(f.op,opcode);
  const j=gr.callers.find(x=>x.entry===f.target);assert.ok(j);
  const dest=pc===15?-3:actual.entries[pc+1];assert.deepEqual(j.next,[dest,dest]);return j.index;
 });
 return {base:bases[0],entry:gr.entry,next:gr.callers.map(x=>x.next[0]),paths};
}
fs.writeFileSync(dest,JSON.stringify({out,add:project('ADD',3),sub:project('SUB',14)}));
console.log('Actual graph identity verified; ',inner,'inner ALU wires;',seen.size,'external exits; 16 callers each ADD/SUB');
