import assert from 'node:assert/strict';
import {compactAdderBlueprint} from './compact-adder-blueprint.mjs';
const key=p=>p.component+'/'+p.port;
function run(a,b,cut=false){
 const g=compactAdderBlueprint(a,b),state=new Map([...g.defs].map(([id,d])=>[id,d.initialState])),out=new Map(g.wires.map(w=>[key(w.from),w.to]));
 if(cut)out.delete('b0/right');
 let cursor=g.entry,hops=0;
 while(cursor){
  if(++hops>200)throw Error('Did not finish');
  const d=g.defs.get(cursor.component),p=d.semantic({input:cursor.port,state:state.get(cursor.component),marble:{id:'control'}});
  if(Object.hasOwn(p,'state'))state.set(cursor.component,p.state);
  const exit=key({component:cursor.component,port:p.output});cursor=out.get(exit);
  if(!cursor){
   if(exit!==key(g.halt))throw Error(exit===key(g.fault)?'Overflow':'Disconnected graph');
   return {sum:[0,1,2,3].reduce((s,i)=>s+(state.get('s'+i)==='right'?1<<i:0),0),hops};
  }
 }
}
let total=0;
for(let a=0;a<8;a++)for(let b=0;b<8;b++){const r=run(a,b);assert.equal(r.sum,a+b);total+=r.hops;}
assert.throws(()=>run(0,1,true),/Disconnected/);
const g=compactAdderBlueprint(0,0);
console.log('PASS all 64 component-graph cases:',g.defs.size,'parts before transport,',g.wires.length,'logical connections,',total,'primitive visits. Cut rejected. Placement NOT solved.');
