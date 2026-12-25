import {CrystalMachine} from './crystal-engine.mjs';
import {ContactPlayer} from './crystal-contact-player.mjs';
import {compactTopPlan,connectionSegments,connectionCursor} from './compact-top-plan.mjs';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const m=new CrystalMachine(JSON.parse(readFileSync(new URL('./register-cell.json',import.meta.url))),readFileSync(new URL('./programs/fibonacci.marbly',import.meta.url),'utf8'));
const p=compactTopPlan(m.cpu),terminalIds=[...new Set(m.cpu.wire.filter(v=>v<0))];let lifts=0;
for(let s=0;s<m.cpu.sites;s++)for(let out=0;out<3;out++){
 const chain=p.chain(s,out),d=m.cpu.wire[s*3+out],target=d>=0?d:2*m.cpu.sites+terminalIds.indexOf(d);
 assert.equal(p.dstX[chain.at(-1)],p.portX(target));
 for(const seg of connectionSegments(p,s,out)){
  if(seg.kind==='powered-up'){assert.ok(seg.to[1]>seg.from[1]);lifts++;}
  else assert.ok(seg.to[1]<=seg.from[1]);
 }
}
const launch=connectionSegments(p,p.n,0);
assert.equal(launch.at(-1).to[0],p.portX(m.cpu.entries[0]));
for(const progress of [0,.25,.5,.75,1])assert.ok(connectionCursor(launch,progress).cell.every(Number.isInteger));
console.log('Routed graph:',p.routeN,'route segments chains;',p.mergerCount,'mergers; bounds',p.bounds,'verified lift occurrences',lifts);
const player=new ContactPlayer(m);let count=0;
while(player.inFlight||m.cursor>=0){player.step();count++;assert.equal(player.shownContacts,count);}
assert.equal(m.read().B,89);assert.equal(count,933940);assert.equal(m.hops,133420);assert.equal(m.instructions,57);
console.log('PASS native contacts: every visible counter exact, all 57 instruction boundaries, B=89');
