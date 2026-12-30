// Presentation-only quotient of the existing transport routes.
// Retain exact endpoints, ordered leaf IDs and height changes; never change
// the actual assembly, contact schedule, geometry, or interpreter.
import assert from 'node:assert/strict';
import {routesOf} from '../../../../../../src/optimizer.js';

const tolerance=1e-7;
const passive=new Set(['StraightTrack','Curve90','Ramp','Beveled seam','FerryElevator',
 'M-08 funnel','T-08','T-17','B-01']);
const supports=new Set(['Support cube','Mounting seat']);
const split=s=>{const i=s.indexOf('.');return [s.slice(0,i),s.slice(i+1)];};
const portHeight=(n,p)=>n?.frames?.[p]?.position?.[1] ?? n?.heights?.[p] ?? null;
const delta=(a,b)=>Number.isFinite(a)&&Number.isFinite(b)?b-a:null;
export function direction(profile) {
  // Any positive-height segment demands work, regardless of net change.
  if(profile.some(d=>d!==null&&d>tolerance))return 'up';
  if(!profile.length||profile.some(d=>d===null))return 'open';
  if(profile.some(d=>d< -tolerance))return 'down';
  return 'level';
}
export function partDirection(n){
  if(n.inputs.length!==1||n.outputs.length!==1)return 'open';
  const d=delta(portHeight(n,n.inputs[0]),portHeight(n,n.outputs[0]));
  if(d!==null)return direction([d]);
  // T-08 is explicitly the downhill ramp in the kit model. No other
  // unplaced part is assigned a height by its marketing name alone.
  return n.kind==='T-08'?'down':'open';
}
const descriptor=(id,n)=>({id,kind:n.kind,inputs:n.inputs,outputs:n.outputs,
  leaf:!n.children.length,track:n.kind==='FerryElevator'?partDirection(n):null});

export function project(root,{pinLift=false}={}){
  const before=JSON.stringify(root.initialState());
  const q=routesOf(root,{
    serialized:true,
    transparent:n=>passive.has(n.kind)&&n.inputs.length===1&&n.outputs.length===1,
    opaque:n=>pinLift&&n.kind==='FerryElevator',
    structure:n=>supports.has(n.kind),
  });
  const height=s=>{const [id,p]=split(s);return portHeight(id===root.id?root:q.kept.get(id)??q.pass.get(id),p);};
  const routes=q.routes.map(({from,to,path})=>{
    const profile=[],word=[];let at=height(from);
    for(const id of path){
      const n=q.pass.get(id),a=portHeight(n,n.inputs[0]),b=portHeight(n,n.outputs[0]);
      profile.push(delta(at,a));const d=delta(a,b);
      profile.push(d);
      word.push({id,kind:n.kind,delta:d});
      at=b;
    }
    profile.push(delta(at,height(to)));
    // An unplaced handoff cannot be certified level. A known internal rise
    // still demands a red arrow, even when another part remains unplaced.
    let result=direction(profile);
    if(result==='open'&&word.length&&word.every(p=>p.kind==='T-08'))result='down';
    return {from,to,path:word,profile,direction:result,net:delta(height(from),height(to))};
  });
  assert.equal(JSON.stringify(root.initialState()),before,'Projection mutated state');
  assert.equal(routes.length,q.routes.length);
  assert.deepEqual(routes.map(({from,to})=>[from,to]),q.routes.map(({from,to})=>[from,to]));
  assert.equal(new Set(routes.flatMap(r=>r.path.map(p=>p.id))).size,q.pass.size);
  assert(![...q.kept.values()].some(n=>supports.has(n.kind)));
  return {parts:[...q.kept].map(([id,n])=>descriptor(id,n)),routes};
}

assert.equal(direction([0,0]),'level');
assert.equal(direction([0,-.06,0]),'down');
assert.equal(direction([-.12,.06,-.03]),'up');
assert.equal(direction([.06,null]),'up');
assert.equal(direction([-.06,null]),'open');
assert.equal(direction([null]),'open');
