// Read-only component plates. All complete rows are observed in the same
// recursive interpreter used by the web booklet. Never route a marble here.
import assert from 'node:assert/strict';
import {describe,startAt} from '../../../../lab/booklet/library/index.mjs';
import {transitionRows,transitionCases} from '../../../../lab/booklet/library/table.mjs';
import {lessons,newRun} from '../../../../lab/booklet/model.mjs';
import {simpleExperiment} from '../../../../lab/booklet/loop/simple.mjs';
import {makeRelay} from '../../../../lab/booklet/relay/model.mjs';
import {roomSession} from '../../../../lab/booklet/relay/semantic.mjs';
import {roomEdges,roomParts} from '../../engine/room-topology.mjs';
import {describeParts} from '../../../../lab/booklet/m08/assembly.mjs';
import {buildDisplay} from '../../../../lab/booklet/part-view.mjs';
import {Vector3} from 'three';
import {project,partDirection} from './transport_projection.mjs';
import {RoomAssembly3D} from '../../../../lab/crystal-room-3d.mjs';

const registry = {};
function directDerivation(lesson){
  const run=newRun(lesson,lesson.example);

  const names=run.n.names??['A','B'];
  const ordinary=['bit','loop','counter','inc','dec'].includes(lesson.direct);
  const ends=lesson.direct==='decjz'?{'-2':'Decremented','-3':'Zero'}:lesson.direct==='fixed-counter'?{'-2':'INC done','-3':'Overflow','-4':'Zero','-5':'DEC done'}:lesson.direct==='bidirectional'?{'-2':'INC done','-3':'Overflow','-4':'Underflow','-5':'DEC done'}:{'-2':'Normal','-3':lesson.direct==='inc'?'Overflow':'Underflow'};
  const name=i=>names[i]??('R'+i);
  const rows=[];
  for(let k=0;k<64;k++){
    const {crossing:c}=run.step();
    const out=ordinary?(c.out===0?'left':'right'):c.out===2?'Lexit':String(c.out);
    const next=c.next>=0?name(c.next>>1)+'.'+(ordinary?'in':c.next%2?'L':'S'):(ends[c.next]??'Public exit');
    rows.push([name(c.site)+'.'+(ordinary?'in':c.entrance),String(1-c.old),String(1-c.bit),out,next]);
    if(run.done||run.laps>0)return rows;
  }
  throw Error('Trace exceeds bound '+lesson.id);
}
function fixtureDerivation(node,id){
  const local=s=>[s.value===null||s.value===undefined?'':String(s.value),...s.held.map(t=>t.material)].filter(Boolean).join(', ')||'∅';
  const sample=id==='barrel'?[['in','B'],['in','C']]:[[id==='merge'?'left':'in','C']];
  const session=node.session(),rows=[];
  for(const [i,[port,material]] of sample.entries()){
    const run=session.run({[port]:[{id:'sample'+i,material}]});
    assert(run.ready);
    for(const e of run.events)rows.push([e.id.split('/').at(-1)+'.'+e.input,local(e.before),local(e.after),e.output??'wait',e.emitted.map(t=>t.material).join(', ')||'∅']);
  }
  return rows;
}

function describeRecord(node, id, extra={}) {
  const rows=transitionRows(node).map(([before,arrived,emitted,after])=>[before,arrived,after,emitted]);
  const cases=transitionCases(node,'protocol').map(c=>({before:c.before,after:c.after,
    arrivals:c.arrivals.map(a=>[a.port,a.token.material]),
    exits:c.exits.map(a=>[a.port,a.token.material]),lap:c.lap??false,error:c.error??null}));
  const parts=node.children.map(c=>({id:c.id,kind:c.kind,inputs:c.inputs,outputs:c.outputs,leaf:!c.children.length}));
  const record={id:node.id,kind:node.kind,inputs:node.inputs,outputs:node.outputs,
    state:node.state,transition:node.transition,geometry:node.geometry,limits:node.limits,
    source:node.source,parts,cases,wires:node.wires.map(({from,to})=>[from,to]),rows,...extra};
  assert(record.rows.length, id+' has no observations');
  if(['simple-loop','direct-loop','direct-counter','direct-inc','direct-dec','merge','magnetic','barrel'].includes(id))
    record.display=project(node,{pinLift:id==='simple-loop'});
  if(['track','lift','ramp'].includes(id))record.track=partDirection(node);
  registry[id]=record;
  return record;
}
const simple=describe(null,'simple-loop',simpleExperiment());
const descendants=n=>[n,...n.children.flatMap(descendants)];
for (const [id,key] of [['track','top-track'],['lift','elevator'],['ramp','ramp']]) {
  const node=descendants(simple).find(n=>n.id===key);
  describeRecord(node,id);
}
describeRecord(simple,'simple-loop');
for(const id of ['direct-bit','direct-loop','direct-counter','direct-inc','direct-dec','direct-shared','direct-decjz','direct-bidirectional','direct-fixed-counter']){
  const lesson=lessons.find(l=>l.id===id);
  const run=newRun(lesson,lesson.example);
  const aliases=Object.fromEntries((run.n.names??(lesson.direct==='decjz'?['A','B']:[])).map((name,i)=>['R'+i,name]));
  describeRecord(describe(run,id),id,{aliases,...(id==='direct-shared'?{}:{derivation:directDerivation(lesson),derivationKind:'macro'})});
}
for(const id of ['merge','barrel','magnetic']) {const node=describe(null,id);describeRecord(node,id,{derivation:fixtureDerivation(node,id),derivationKind:'leaf'});}
describeRecord(makeRelay(0),'relay');
for(const [key,single] of [['direct-shared',true],['relay',false]]){
 const run=roomSession(0,{priority:'C',single}), rows=[];
 for(let i=0;i<32;i++){
  const r=run.step(i===0?'L':undefined);
  rows.push([r.contact,r.marbles.B,r.marbles.C,String(r.pose),r.ready?'Ready':'In flight']);
  if(r.ready){assert.equal(r.pose,1);break;}
 }
 assert.equal(rows.at(-1).at(-1),'Ready');
 Object.assign(registry[key],{derivation:rows,derivationKind:'room'});
}

// The phase controller is an exact open cut of the single-barrel Shared Bit:
// the helper leaves for the data rocker and must return through a sorter.
// The complete Shared Bit trace is the evidence; this does not certify a new 3D assembly.
const keep=new Set(['B','X','C','H']);
const boundary=new Map([['L.out','phase.request'],['H.data','H.data'],['D.in','phase.flip'],
 ['C.exit','C.exit'],['Lexit.in','phase.done'],['S0.helper','phase.return'],['S1.helper','phase.return']]);
const wires=roomEdges.filter(({from,to})=>keep.has(from.split('.')[0])&&keep.has(to.split('.')[0])||
   (keep.has(from.split('.')[0])&&boundary.has(to))||(boundary.has(from)&&keep.has(to.split('.')[0])))
 .map(({from,to})=>[boundary.get(from)??from,boundary.get(to)??to]);
const unique=[...new Map(wires.map(w=>[w.join('|'),w])).values()];
assert.equal(unique.length,9);
const trace=[];
for(const priority of ['B','C'])for(const pose of [0,1]){
  const r=roomSession(pose,{priority,single:true});
  let snapshot=r.snapshot(), states=[], flips=0, second=false;
  for(let i=0;i<32;i++){
    snapshot=r.step(i===0?'L':undefined);
    states.push([snapshot.contact,snapshot.marbles.B,snapshot.marbles.C,snapshot.bits.C,snapshot.bits.H,snapshot.pose]);
    if(snapshot.contact==='D')flips++;
    if(snapshot.paths.some(p=>p.from==='C.exit')){assert.equal(flips,1);second=true;}
    if(snapshot.ready)break;
  }
  assert(snapshot.ready&&second&&flips===1&&snapshot.bits.C===1&&snapshot.bits.H===1&&snapshot.pose===1-pose);
  if(priority==='C'&&pose===0)trace.push(...states);
}
registry.phase={id:'phase',kind:'Two-meeting phase controller',inputs:['request','return'],outputs:['flip','done'],
 state:'Tray occupancy, two phase rocker poses, marbles in flight. Ready: B in barrel, C and H rockers at 1.',
 transition:'Accept marble C at request. Emit B to flip. Wait for the same B at return. Emit C at done; return B home. No data bit is owned here.',
 geometry:'Source Shared Bit geometry shown as an extracted, unplaced logical model; real connecting tracks are not certified.',
 limits:'The return must be from exactly one data-rocker visit. A missing return prevents completion.',
 parts:roomParts.filter(p=>keep.has(p.id)).map(p=>({id:p.id,kind:p.role,inputs:p.inputs,outputs:p.outputs,leaf:p.role==='phase lever'})),
 wires:unique,rows:[['Ready','request · C','Waiting for B','flip · B'],['Waiting for B','return · B','Ready','done · C']],
 cases:[{before:'Ready',after:'Waiting for B',arrivals:[['request','C']],exits:[['flip','B']]},
        {before:'Waiting for B',after:'Ready',arrivals:[['return','B']],exits:[['done','C']]}],
 trace,source:'research/vtech/papers/umc-course/engine/room-topology.mjs'};
const scene=new RoomAssembly3D({addEventListener(){}},{},{compactSchematic:true});
registry.phase.polys=scene.staticPieces.filter(({p})=>keep.has(p.id)).flatMap(({p,variants})=>
 variants[p.role==='phase lever'?1:0].polys.map(f=>({owner:p.id,color:f.color,vertices:f.v.map(v=>v.toArray())})));
registry.phase.anchors=Object.fromEntries(scene.staticPieces.filter(({p})=>keep.has(p.id)).map(({p})=>[p.id,p.anchor]));
// Isolated 3D plates are the visible meshes from the actual loop fixture.
const fixture=simpleExperiment();
const exp={...describeParts(fixture.circuit),entry:fixture.marble.position};
const display=buildDisplay(exp,true);
display.world.updateMatrixWorld(true);
for(const [key,owner] of [['track','top-track'],['ramp','ramp'],['lift','elevator']]){
 const faces=[];
 for(const group of display.bodies.values())if(group.userData.owner===owner){
  group.traverseVisible(mesh=>{
   if(!mesh.isMesh)return;
   const g=mesh.geometry, a=g.attributes.position, indices=g.index?.array;
   for(let i=0;i<(indices?.length??a.count);i+=3){
    const vertices=[0,1,2].map(j=>new Vector3().fromBufferAttribute(a,indices?indices[i+j]:i+j).applyMatrix4(mesh.matrixWorld).toArray());
    faces.push({owner,color:'#'+mesh.material.color.getHexString(),vertices});
   }
  });
 }
 assert(faces.length,key);
 registry[key].polys=faces;
}
console.log(JSON.stringify(registry));
