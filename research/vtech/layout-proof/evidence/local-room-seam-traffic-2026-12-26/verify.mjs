import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {roomStart, roomTick, roomCollect} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {elaborateRoom, canonicalRoomPosition, nativeEventPath, roomEdges} from '../../../papers/umc-course/engine/room-topology.mjs';

const root='../../../papers/umc-course/engine/';
const hashes=Object.fromEntries(['one-barrel-net.mjs','room-topology.mjs'].map(f=>[f,createHash('sha256').update(readFileSync(new URL(root+f,import.meta.url))).digest('hex')]));
assert.equal(hashes['room-topology.mjs'],'dddc0427a3075891019e4657d8a8b3c52d62ac5dbc18d5ad2d22ce36a288e673');
assert.equal(hashes['one-barrel-net.mjs'],'db73bc99bfc27d9aea0cea8da8be9a886df0a259892a55d22570a308f182a5d3');
const layout=elaborateRoom();
const edges=layout.routes;
const beforeSeam=8, afterSeam=12;
assert.deepEqual([edges[beforeSeam].from,edges[beforeSeam].to,edges[afterSeam].from,edges[afterSeam].to],['merge3.out','B.in','B.out','X.in']);
const chain=(from,to)=>{
 const p=layout.chains.get(from);
 assert(p?.length);
 assert.equal(edges[p[0]].from,from);
 assert.equal(edges[p.at(-1)].to,to);
 for(let i=1;i<p.length;i++)assert.equal(edges[p[i-1]].to.split('.')[0],edges[p[i]].from.split('.')[0]);
 return p;
};
// A geometry highlight is a set of occupied edges, not an individual-token
// transport receipt. A paired barrel discharge uses the same link twice.
function tokenPaths(e){
 const roles=e.who==='both'?['control','helper']:[e.who];
 return roles.map(who=>{
  const a=canonicalRoomPosition(e.before[who],who);
  const b=canonicalRoomPosition(e.room[who],who);
  const matching=roomEdges.filter(l=>l.from.split('.')[0]===a&&l.to.split('.')[0]===b);
  assert.equal(matching.length,1);
  const {from,to}=matching[0];
  return {who,links:chain(from,to)};
 });
}
const count=(paths,id)=>paths.reduce((n,p)=>n+p.links.filter(x=>x===id).length,0);
const occupancy=s=>Number(s.control==='barrel')+Number(s.helper==='barrel');
const rows=[];
let schedules=0, events=0, flowChecks=0, undetectedVisualUnderCount=0, branchCalls=0, blindCalls=0;
for(let line=0;line<2;line++)for(let bit=0;bit<2;bit++)for(let stage=0;stage<3;stage++){
 const start=roomStart(line,bit,stage);
 const outcomes=new Map();
 const input={who:'control',links:line?chain('L.out','B.in'):chain('S.out','D.in')};
 const startArrivals=count([input],beforeSeam);
 // Before the external arrival only the resident helper can be parked.
 assert.equal(occupancy(start),Number(stage===0)+startArrivals);
 function walk(s,ticks,arrivals,departures,visualDepartures){
  const p=roomCollect(s);
  if(p){
   assert.equal(p.bit,1-bit);
   assert.equal(p.channel,line?2:bit);
   assert.equal(ticks+p.stage,(line?12:2)+stage);
   assert.equal(departures,4*line);
   assert.equal(arrivals-departures,Number(p.stage===0)-Number(stage===0));
   if(line){assert.equal(visualDepartures,2);undetectedVisualUnderCount++;}
   else assert.equal(visualDepartures,0);
   schedules++;line?blindCalls++:branchCalls++;
   const key=JSON.stringify({endStage:p.stage,ticks,arrivals,departures,visualDepartures});
   outcomes.set(key,(outcomes.get(key)??0)+1);
   return;
  }
  assert(ticks<14);
  const choices=new Map();
  for(const priority of [false,true]){
   const e=roomTick(s,priority);
   assert(e);
   choices.set(JSON.stringify(e),e);
  }
  for(const e of choices.values()){
   const ev={...e,before:s};
   const paths=tokenPaths(ev),a=count(paths,beforeSeam),d=count(paths,afterSeam);
   const shown=nativeEventPath(layout,ev);
   // Every unique traversed link matches the existing rendering path.
   assert.deepEqual([...new Set(paths.flatMap(p=>p.links))],shown);
   assert.equal(a-d,occupancy(e.room)-occupancy(s));
   if(e.who==='both')assert.equal(d,2);
   events++;flowChecks++;
   walk(e.room,ticks+1,arrivals+a,departures+d,visualDepartures+shown.filter(x=>x===afterSeam).length);
  }
 }
 walk(start,0,startArrivals,0,0);
 rows.push({line,bit,stage,terminalPaths:[...outcomes].map(([key,n])=>({...JSON.parse(key),n}))});
}
assert.equal(schedules,branchCalls+blindCalls);
assert(schedules>0&&branchCalls>0&&blindCalls>0);
assert.equal(undetectedVisualUnderCount,blindCalls);
// Explicit finite negative control: a set-of-links receipt drops a token
// for each of the two discharges. It cannot be used for lift telemetry.
console.log(JSON.stringify({scope:'finite conditional room transition model, not physical time or stock fit',hashes,seams:{beforeSeam,afterSeam},schedules,events,flowChecks,branchCalls,blindCalls,visualUnderCountOnAllBlindPaths:undetectedVisualUnderCount,rows},null,2));
