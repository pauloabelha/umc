import assert from 'node:assert/strict';
import {collectorAdderBlueprint} from './collector-adder-blueprint.mjs';
const key=p=>p.component+'/'+p.port;
const cells=y=>{const n=Math.round(y/.03);assert.ok(Math.abs(y-n*.03)<1e-8);return n;};
function blueprint(a,b,width){
 const g=collectorAdderBlueprint(a,b,{width});
 if(width===2)for(const prefix of ['dm1','im1']){
  const a=prefix+'-m03',b=prefix+'-t10';
  const en=g.wires.filter(w=>w.to.component===a),md=g.wires.filter(w=>w.from.component===a),ex=g.wires.filter(w=>w.from.component===b);
  assert.equal(en.length,1);assert.equal(md.length,1);assert.equal(ex.length,1);assert.equal(md[0].to.component,b);
  for(const [id,input] of [[a,en[0].to.port],[b,md[0].to.port]]){
   const d=g.defs.get(id),m={id:'control'},p=d.semantic({input,state:d.initialState,marble:m});assert.equal(d.initialState,null);assert.equal(p.output,'out');assert.deepEqual(p.marble,m);assert.ok(!Object.hasOwn(p,'state'));
  }
  g.wires=g.wires.filter(w=>![a,b].includes(w.from.component)&&![a,b].includes(w.to.component));g.wires.push({from:en[0].from,to:ex[0].to});g.defs.delete(a);g.defs.delete(b);
 }
 return g;
}
const weightGraph=g=>g.wires.map(({from,to})=>{
 const mate=from.component.endsWith('-m03')&&to.component.endsWith('-t10');
 const w=cells(g.defs.get(to.component).ports[to.port].position[1])-cells(g.defs.get(from.component).ports[from.port].position[1]);
 return {u:from.component,v:to.component,from:key(from),to:key(to),mate,weight:w+(mate||to.component==='b0'?0:2)};
});
const results=[];
for(const width of [2,3]){
 const base=blueprint(0,0,width),edges=weightGraph(base),index=new Map(edges.map((e,i)=>[e.from,i])),loops=[],runs=[];
 function walk(u,path,seen){
  for(let i=0;i<edges.length;i++){const e=edges[i];if(e.u!==u)continue;
   if(e.v==='b0')loops.push([...path,i]);else if(!seen.has(e.v))walk(e.v,[...path,i],new Set([...seen,e.v]));
  }
 }
 walk('b0',[],new Set(['b0']));
 for(let a=0;a<2**width;a++)for(let b=0;b<2**width;b++){
  const g=blueprint(a,b,width),state=new Map([...g.defs].map(([id,d])=>[id,d.initialState])),wire=new Map(g.wires.map(w=>[key(w.from),w.to]));
  let cursor=g.entry,marble={id:'control'},trace=[],exit;
  while(cursor){
   assert.ok(trace.length<1024);
   const d=g.defs.get(cursor.component),r=d.semantic({input:cursor.port,state:state.get(cursor.component),marble});assert.equal(r.marble.id,marble.id);
   if(Object.hasOwn(r,'state'))state.set(cursor.component,r.state);marble=r.marble;exit=key({component:cursor.component,port:r.output});cursor=wire.get(exit);
   if(cursor){const i=index.get(exit);assert.equal(edges[i].to,key(cursor));trace.push(i);}
  }
  assert.equal(exit,key(g.halt));let decoded=0;
  for(let i=0;i<=width;i++)if(state.get('s'+i)==='right')decoded+=2**i;
  assert.equal(decoded,a+b);for(let i=0;i<width;i++)assert.equal(state.get('b'+i),'right');runs.push({a,b,trace,exit,decoded});
 }
 results.push({width,edges,vertices:[...base.defs.keys()],loops,runs});
}
console.log(JSON.stringify(results,null,2));
