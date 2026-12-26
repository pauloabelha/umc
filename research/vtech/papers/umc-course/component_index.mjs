// Read-only teaching index; neither compiler nor execution semantics is changed.
// A root owns switch instances; each instance owns the native seven-device
// template, plus explicit transport merges. Wires are NOT tree edges.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {makeCPU} from './engine/bit-cpu.mjs';
import {roomParts,roomEdges,elaborateRoom,nativeEventPath} from './engine/room-topology.mjs';
const receipts=JSON.parse(fs.readFileSync(new URL('receipts.json',import.meta.url)));
const template=elaborateRoom();
const leaves=roomParts.map(p=>({id:p.id,role:p.role,stock:p.stock}));
const byId=new Map(leaves.map(p=>[p.id,p]));
assert.equal(leaves.length,7);
const actualMerges=template.pieces.filter(p=>p.role==='merge').map(p=>p.id);
assert.equal(actualMerges.length,5);
assert.equal(template.routes.length,20);
let visits=0,contacts=0;
const examples=receipts.map(r=>{
 const s=r.sample, cpu=makeCPU(r.architecture);
 assert.deepEqual(Array.from(cpu.wire),s.wire);
 assert.deepEqual(cpu.entries,s.topology.entries);
 assert.equal(cpu.names.length,s.topology.sites);
 for(const e of s.events){
  assert.ok(e.site>=0 && e.site<cpu.names.length);
  assert.equal(cpu.wire[3*e.site+e.out],e.next);
  visits++;
 }
 const sampleContacts=[...s.micro,...s.nativeData].map(e=>{
  const raw=e.part.split(' · ')[0];
  const id=({A0:'S0',A1:'S1','S₀':'S0','S₁':'S1'})[raw]??raw;
  assert.ok(byId.has(id), 'unrecognized contact '+raw);
  const routes=nativeEventPath(template,e);
  assert.ok(routes.length>0 && routes.every(x=>x>=0&&x<template.routes.length));
  contacts++;
  return {site:e.site,name:cpu.names[e.site],leaf:id,who:e.who,routes};
 });
 const used=s.events.find(e=>e.entrance==='S')??s.events[0];
 return {id:r.id,sites:cpu.names.length,leafSites:7*cpu.names.length,
     mergeSites:5*cpu.names.length,localTransportConnections:20*cpu.names.length,
     names:cpu.names,example:{site:used.site,name:cpu.names[used.site]},contacts:sampleContacts};
});
fs.writeFileSync(new URL('component-index.json',import.meta.url),JSON.stringify({
 model:'conditional native device template, not a stock-part assembly',
 leaves,merges:actualMerges,logicalWires:roomEdges,localTransportConnections:template.routes.map(({id,from,to})=>({id,from,to})),examples
},null,2));
console.log('Indexed',examples.length,'examples;',visits,'ideal visits;',contacts,'recorded native contact entries; exact wire arrays checked');
