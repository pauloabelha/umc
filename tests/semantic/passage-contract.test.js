import test from 'node:test';
import assert from 'node:assert/strict';
import { Component } from '../../src/component.js';
import { passSemantically } from '../../src/backends/semantic.js';

const port=direction=>({direction,position:[0,0,0],up:[0,1,0],normal:[1,0,0]});
const primitive=semantic=>new Component({name:'Probe',expectedDuration:2,
  ports:{in:port('input'),out:port('output')},
  initialState:{counter:0},semantic,
  physical(){throw new Error('No physics in a semantic contract');}
}).instantiate('probe');
const marble={id:'m'};

test('reject unknown ports, invalid IDs and invalid speed before executing a component',()=>{
  const p=primitive(()=>assert.fail('The primitive should not have been called'));
  for(const input of ['out','unknown']) assert.throws(()=>passSemantically(p,marble,input),/input/);
  for(const bad of [{},null,{id:3},{id:''}]) assert.throws(()=>passSemantically(p,bad),/identified/);
  for(const speed of [0,-1,Infinity,NaN]) assert.throws(()=>passSemantically(p,marble,'in',{speed}),/speed/);
});

test('reject replacement marble, wrong output and invalid duration',()=>{
  const receipts=[
    [{marble:{id:'replacement'},output:'out'},/identity/],
    [{marble,output:'in'},/output/],
    ...[null,-1,NaN,Infinity].map(duration=>[{marble,output:'out',duration},/duration/])
  ];
  for(const [result,error] of receipts) assert.throws(()=>passSemantically(primitive(()=>result),marble),error);
});

test('one passage owns its metadata and the handler gets a private state copy',()=>{
  const incoming={counter:3};
  const p=primitive(({marble,state})=>{
    state.counter++;
    return {marble,state,output:'out',component:'neighbor',input:'fake',mode:'physical'};
  });
  const result=passSemantically(p,marble,'in',{state:incoming,speed:4});
  assert.deepEqual(result,{marble,state:{counter:4},output:'out',component:'probe',input:'in',mode:'semantic',duration:.5});
  assert.deepEqual(incoming,{counter:3});
});
