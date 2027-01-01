// Read only the actual compact circuit from the pinned Main checkout.
// usage: node check.mjs /path/to/umc
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath,pathToFileURL} from 'node:url';
import {execFileSync} from 'node:child_process';
const dir=path.dirname(fileURLToPath(import.meta.url));
const fixture=JSON.parse(fs.readFileSync(path.join(dir,'fixture.json'),'utf8'));
const checkout=process.argv[2];
assert(checkout,'Supply a checkout with the pinned actual compact circuit sources');
const pinned={
  'research/vtech/lab/booklet/m08/assembly.mjs':'178e307f78cf6a942bc8a14937eff7835259dc53',
  'research/vtech/lab/booklet/compact/assembly.mjs':'618ea4e74d6afcb39c40ca9c968b1093eb9546f5'
};
for(const [p,sha] of Object.entries(pinned))assert.equal(execFileSync('git',['hash-object',p],{cwd:checkout,encoding:'utf8'}).trim(),sha,p);
const {makeCompact}=await import(pathToFileURL(path.resolve(checkout,Object.keys(pinned)[1])).href);
const {circuit}=makeCompact();const part=id=>circuit.instances.find(p=>p.id===id);
const A=part('A'),Y=part('merge'),L=part('lift');
const endpoints=circuit.connections.filter(e=>e.to.component==='merge'||e.from.component==='merge');
assert.deepEqual(endpoints.map(e=>[e.from.component+'.'+e.from.port,e.to.component+'.'+e.to.port]),[['A.left','merge.left'],['A.right','merge.right'],['merge.out','lift.in']]);
const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0),neg=a=>a.map(x=>-x);
const eq=(a,b)=>a.every((x,i)=>Math.abs(x-b[i])<1e-10);
const dotA=dot(A.component.ports.left.normal,A.component.ports.right.normal);
const dotJ=dot(fixture.nominal_port_faces_from_plan.left,fixture.nominal_port_faces_from_plan.right);
assert.equal(dotA,1);assert.equal(dotJ,-1);
for(const side of ['left','right'])assert(eq(A.component.ports[side].normal,neg(Y.component.ports[side].normal)));
function yaw(v,k){const [x,y,z]=v;return [[x,y,z],[z,y,-x],[-x,y,-z],[-z,y,x]][k];}
const orientationTests=[];
for(let k=0;k<4;k++)for(const swapped of [false,true]){
 const p=fixture.nominal_port_faces_from_plan;
 const normals=[yaw(p[swapped?'right':'left'],k),yaw(p[swapped?'left':'right'],k)];
 const alignment=normals.map((n,i)=>dot(n,neg(A.component.ports[['left','right'][i]].normal)));
 const errors=alignment.map(d=>Math.round(Math.acos(d)*180/Math.PI));
 assert(!errors.every(d=>d===0));
 orientationTests.push({quarterTurns:k,swapped,angularErrorsDegrees:errors,maxError:Math.max(...errors)});
}
const ids=new Set(fixture.pieces.map(x=>x.id));
for(const [a,b] of fixture.proposed_flow_edges)assert(ids.has(a)&&ids.has(b));
const next=new Map(fixture.proposed_flow_edges);assert.equal(next.size,fixture.proposed_flow_edges.length);
const trace=(id,cut)=>{const visited=[];while(id){assert(!visited.includes(id));visited.push(id);if(cut===id)return visited;id=next.get(id)}return visited;};
const paths=['left-feed','right-feed'].map(s=>trace(s));
for(const p of paths)assert.equal(p.at(-1),'out-receiver');
let cuts=0;
for(const p of paths)for(const point of p.slice(0,-1)){assert.notEqual(trace(p[0],point).at(-1),'out-receiver');cuts++;}
const counts={};for(const p of fixture.pieces)counts[p.part]=(counts[p.part]??0)+1;
assert.deepEqual(counts,{'T-16':1,'M-07':1,'B-02':3,'B-01':4,'B-05':2,'T-05':2,'T-06':2,'B-03':2});
console.log(JSON.stringify({source:fixture.source,sourceBlobs:pinned,manualPartCounts:counts,manualProposedFlowPaths:paths,graphCutChecks:cuts,compactActualPorts:{A:A.component.ports,merge:Y.component.ports,lift:L.component.ports},dotProducts:{compactOutgoing:dotA,nominalT16Inlets:dotJ},orientationTests,minimumWorstNominalAngularErrorDegrees:Math.min(...orientationTests.map(t=>t.maxError)),rigidDirectReplacementAtBothPorts:false,physicalTrials:0},null,2));
