import assert from 'node:assert/strict';
import {makeCPU,assemble,loadCPU,BitCPU} from './bit-cpu.mjs';
import {lowerToLattice} from './vtech-layout.mjs';
import {LatticeIndex} from './top-lattice.mjs';
const cpu=makeCPU({slots:2}),plan=lowerToLattice(cpu),index=new LatticeIndex(plan);let inspected=0,transfers=0,max=0;
for(let i=0;i<cpu.initial.length;i++)for(let out=0;out<3;out++){
 const dst=cpu.wire[i*3+out],c=index.transfer(i,out,dst);max=Math.max(max,c.total);
 for(const part of c.parts)for(const k of [part.start,Math.min(part.end-1,part.start+1),part.end-1]){const p=c.seek(k);assert.ok(p.cell.every(Number.isInteger));assert.ok(p.owner);inspected++;}
 assert.ok(c.seek(c.total).owner);assert.ok(c.done);transfers++;
}
const p=assemble(cpu,'TGL 0,done,done\ndone: HALT'),m=new BitCPU(cpu,loadCPU(cpu,p,0));let n=0;while(m.cursor>=0){const e=m.step(),t=index.transfer(e.site,e.out,e.next);t.advance(t.total);assert.ok(t.done);n++;}assert.equal(m.observe().data,1);
console.log(JSON.stringify({sites:cpu.initial.length,transfers,inspectedCells:inspected,maxTransferCells:max,actualProgramCrossings:n,scope:'compressed conditional lattice; no fabricated switch interior'},null,2));
