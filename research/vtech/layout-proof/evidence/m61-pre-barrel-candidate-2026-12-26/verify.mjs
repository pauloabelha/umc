import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {roomStart,roomTick,roomCollect} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {elaborateRoom,canonicalRoomPosition,roomEdges} from '../../../papers/umc-course/engine/room-topology.mjs';

const files=['room-topology.mjs','one-barrel-net.mjs'];
const hashes=Object.fromEntries(files.map(f=>[f,createHash('sha256').update(readFileSync(new URL('../../../papers/umc-course/engine/'+f,import.meta.url))).digest('hex')]));
assert.deepEqual(hashes,{'room-topology.mjs':'dddc0427a3075891019e4657d8a8b3c52d62ac5dbc18d5ad2d22ce36a288e673','one-barrel-net.mjs':'db73bc99bfc27d9aea0cea8da8be9a886df0a259892a55d22570a308f182a5d3'});
const layout=elaborateRoom();
assert.deepEqual(layout.routes.slice(6,9).map(({id,from,to})=>({id,from,to})),[
 {id:6,from:'merge2.out',to:'merge3.left'},
 {id:7,from:'S1.helper',to:'merge3.right'},
 {id:8,from:'merge3.out',to:'B.in'}
]);
const token=(who,from)=>{
 const chain=layout.chains.get(from);
 assert(chain);
 const inputs=chain.filter(e=>e===6||e===7);
 assert.equal(inputs.length,Number(chain.includes(8)));
 if(!inputs.length)return null;
 return (inputs[0]===6?'L':'R')+(who==='control'?'C':'H');
};
const words=new Map(),states=[];
let schedules=0,contactPrefixes=0;
for(let line=0;line<2;line++)for(let bit=0;bit<2;bit++)for(let stage=0;stage<3;stage++){
 const own=new Map();
 const add=(map,key)=>map.set(key,(map.get(key)??0)+1);
 const initial=token('control',line?'L.out':'S.out');
 function walk(s,w,ticks){
  const p=roomCollect(s);
  if(p){
   assert.equal(p.bit,1-bit);assert.equal(p.channel,line?2:bit);
   assert.equal(ticks+p.stage,(line?12:2)+stage);
   assert.equal(w.length+Number(p.stage!==0),4*line+Number(stage!==0));
   schedules++;
   const key=w.join(' ');add(words,key);add(own,key);return;
  }
  assert(ticks<14);
  const choices=new Map([false,true].map(a=>{const e=roomTick(s,a);assert(e);return [JSON.stringify(e),e]}));
  for(const e of choices.values()){
   const out=[];
   for(const who of e.who==='both'?['control','helper']:[e.who]){
    const a=canonicalRoomPosition(s[who],who),b=canonicalRoomPosition(e.room[who],who);
    const matches=roomEdges.filter(x=>x.from.split('.')[0]===a&&x.to.split('.')[0]===b);
    assert.equal(matches.length,1);
    const v=token(who,matches[0].from);if(v)out.push(v);
   }
   // No simultaneous arrival at this merge is represented by a model tick.
   // A physical lift still needs timing and mixed-burst tests.
   assert(out.length<=1);contactPrefixes++;
   walk(e.room,[...w,...out],ticks+1);
  }
 }
 walk(roomStart(line,bit,stage),initial?[initial]:[],0);
 states.push({line,bit,stage,words:Object.fromEntries([...own].sort())});
}
assert.equal(schedules,560);assert.equal(contactPrefixes,1732);
const alphabet=[...new Set([...words.keys()].flatMap(w=>w.split(' ').filter(Boolean)))].sort();
assert.deepEqual(alphabet,['LC','LH','RH']);
const adjacencies=[...new Set([...words.keys()].flatMap(w=>{const a=w.split(' ').filter(Boolean);return a.slice(1).map((x,i)=>a[i]+' '+x)}))].sort();
const excludesLeftHelper=[...words].filter(([w])=>w.split(' ').includes('LH')).reduce((n,[,count])=>n+count,0);
const sameFeedMixed=[...words].filter(([w])=>w.split(' ').includes('LC')&&w.split(' ').includes('LH')).reduce((n,[,count])=>n+count,0);
assert(excludesLeftHelper>0&&sameFeedMixed>0);
console.log(JSON.stringify({scope:'logical first-exit input words, no physical timing or capacity claim; C/H are logical roles not assigned material',hashes,schedules,contactPrefixes,alphabet,adjacencies,excludesLeftHelper,sameFeedMixed,words:Object.fromEntries([...words].sort()),states},null,2));
