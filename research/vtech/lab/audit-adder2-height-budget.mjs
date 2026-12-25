// Source-bound transport optimization. No placed geometry or physical trial.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {collectorAdderBlueprint} from './collector-adder-blueprint.mjs';
import {makeCollectorAdder,collectorAdderResult} from './collector-adder-machine.mjs';
import {modelRoutePart} from './model-port-router.mjs';
import plan from './collector-adder2-plan.json' with {type:'json'};

const key=p=>p.component+'/'+p.port;
const ids=['b0','b1','s0','s1','s2'];
const removed=new Set(['dm1-m03','dm1-t10','im1-m03','im1-t10']);
const cells=y=>{const n=Math.round(y/.03);assert.ok(Math.abs(y-n*.03)<1e-8);return n;};
const liftRise=cells(modelRoutePart('lift-M09').ports.out.position[1]);
assert.equal(liftRise,2);
// Contract only the source blueprint's two actual unary, stateless stacks.
// No stateful switch is removed. Every remaining logical port stays the same.
function contracted(a,b){
 const g=collectorAdderBlueprint(a,b,{width:2});
 for(const prefix of ['dm1','im1']){
  const a=prefix+'-m03',b=prefix+'-t10';
  const entry=g.wires.filter(w=>w.to.component===a),middle=g.wires.filter(w=>w.from.component===a),exit=g.wires.filter(w=>w.from.component===b);
  assert.equal(entry.length,1);assert.equal(middle.length,1);assert.equal(exit.length,1);
  assert.equal(middle[0].to.component,b);assert.equal(g.wires.filter(w=>w.to.component===b).length,1);
  for(const [id,input] of [[a,entry[0].to.port],[b,middle[0].to.port]]){
   const d=g.defs.get(id);assert.equal(d.initialState,null);
   const marble={id:'control'},p=d.semantic({input,state:null,marble});
   assert.equal(p.output,'out');assert.deepEqual(p.marble,marble);assert.ok(!Object.hasOwn(p,'state'));
  }
  g.wires=g.wires.filter(w=>![a,b].includes(w.from.component)&&![a,b].includes(w.to.component));
  g.wires.push({from:entry[0].from,to:exit[0].to});
  g.defs.delete(a);g.defs.delete(b);
 }
 return g;
}
function coreRun(g){
 const state=new Map([...g.defs].map(([id,d])=>[id,d.initialState])),wire=new Map(g.wires.map(w=>[key(w.from),w.to]));
 let cursor=g.entry,marble={id:'control'},trace=[],exit;
 while(cursor){
  assert.ok(trace.length<256);
  const d=g.defs.get(cursor.component),before=state.get(cursor.component),r=d.semantic({input:cursor.port,state:before,marble});
  assert.equal(r.marble.id,marble.id);if(Object.hasOwn(r,'state'))state.set(cursor.component,r.state);marble=r.marble;
  trace.push({id:cursor.component,input:cursor.port,output:r.output,before,after:state.get(cursor.component)});
  exit=key({component:cursor.component,port:r.output});cursor=wire.get(exit);
 }
 assert.equal(exit,key(g.halt));return {trace,exit,final:ids.map(x=>state.get(x))};
}
let originalVisits=0,reducedVisits=0,placedVisits=0;
const traces=[];
for(let a=0;a<4;a++)for(let b=0;b<4;b++){
 const orig=collectorAdderBlueprint(a,b,{width:2}),full=coreRun(orig),small=coreRun(contracted(a,b));
 const placed=makeCollectorAdder(a,b,{width:2,plan});let actual=[],event,n=0;
 while(placed.assembly.cursor){
  event=placed.assembly.step();n++;
  if(orig.defs.has(event.component))actual.push({id:event.component,input:event.input,output:event.output,before:event.before,after:event.after});
 }
 assert.deepEqual(actual,full.trace);assert.equal(collectorAdderResult(placed,event),a+b);
 assert.deepEqual(full.trace.filter(e=>!removed.has(e.id)),small.trace);
 assert.deepEqual(full.final,small.final);assert.equal(full.exit,small.exit);
 originalVisits+=full.trace.length;reducedVisits+=small.trace.length;placedVisits+=n;
 traces.push({a,b,original:full.trace.map(e=>e.id),reduced:small.trace.map(e=>e.id)});
}
const weightGraph=(g,gap)=>g.wires.map(({from,to})=>{
 const mate=from.component.endsWith('-m03')&&to.component.endsWith('-t10');
 const w=cells(g.defs.get(to.component).ports[to.port].position[1])-cells(g.defs.get(from.component).ports[from.port].position[1]);
 return {u:from.component,v:to.component,from:key(from),to:key(to),mate,weight:w+(mate||to.component==='b0'?0:gap)};
});
function certify(g,gap,traceKind){
 const all=weightGraph(g,gap),cut=all.find(e=>e.v==='b0');
 assert.equal(all.filter(e=>e.v==='b0').length,1);assert.ok(!cut.mate);
 const edges=all.filter(e=>e!==cut),deg=new Map([...g.defs.keys()].map(id=>[id,0]));
 for(const e of edges)deg.set(e.v,deg.get(e.v)+1);
 const q=[...deg].filter(([,n])=>n===0).map(([id])=>id),depth=new Map(q.map(id=>[id,0])),pred=new Map();
 assert.deepEqual(q,['b0']);
 for(let k=0;k<q.length;k++)for(const e of edges.filter(e=>e.u===q[k])){
  const next=depth.get(e.u)+e.weight;
  if(next>(depth.get(e.v)??-Infinity)){depth.set(e.v,next);pred.set(e.v,e);}
  deg.set(e.v,deg.get(e.v)-1);if(!deg.get(e.v))q.push(e.v);
 }
 assert.equal(q.length,g.defs.size); // all cycles cut
 for(const e of edges)assert.ok(depth.get(e.u)+e.weight<=depth.get(e.v));
 for(const e of edges.filter(e=>e.mate))assert.equal(depth.get(e.u),depth.get(e.v));
 const gain=depth.get(cut.u)+cut.weight-depth.get(cut.v);
 const path=[cut];for(let u=cut.u;u!==cut.v;){const e=pred.get(u);assert.ok(e);path.unshift(e);u=e.u;}
 assert.equal(path.reduce((s,e)=>s+e.weight,0),gain); // matching lower bound
 const cycle=[...path.map(e=>e.u),cut.v];
 let witness=null;
 for(const tr of traces)if(tr[traceKind].some((_,i)=>cycle.every((id,j)=>tr[traceKind][i+j]===id)))witness={a:tr.a,b:tr.b};
 return {parts:g.defs.size,wires:all.length,gap,cut,depth:Object.fromEntries(depth),all,criticalCycle:cycle,witness,minimumReturnGainCells:gain,minimumModelWheelRises:Math.ceil(gain/liftRise)};
}
const original=collectorAdderBlueprint(0,0,{width:2}),small=contracted(0,0);
const receipts=[0,2].map(gap=>({gap,original:certify(original,gap,'original'),reduced:certify(small,gap,'reduced')}));
assert.deepEqual(receipts.map(r=>[r.original.minimumReturnGainCells,r.reduced.minimumReturnGainCells]),[[34,26],[50,38]]);
assert.ok(receipts[1].reduced.witness);assert.ok(receipts[1].original.witness); // critical cycle really occurs on a valid input
console.log(JSON.stringify({scope:'Height constraints and source-model trace only; no physical assembly, collision or fit claim.',planSha256:createHash('sha256').update(readFileSync(new URL('./collector-adder2-plan.json',import.meta.url))).digest('hex'),all16Pairs:true,placedVisits,originalVisits,reducedVisits,retainedStatesCompared:80,originalModelWheels:plan.placements.filter(p=>p.recipe.name==='lift-M09').length,liftRiseCells:liftRise,receipts},null,2));
