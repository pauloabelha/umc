// Route shapes for the current Guard placement; neither is a stock BOM.
// Their shapes are data over the shared frame compiler, not a second simulator.
import assert from 'node:assert/strict';
import {Circuit} from '../../../../../src/circuit.js';
import {confluence} from '../joint-room/confluence.mjs';
import {frameRoute} from './frame-route.mjs';
import {cubeWheel} from '../compact/wheel.mjs';
import {trimInlet,collar,relieveTrackInlet} from '../compact-room/trim.mjs';
import {ramp} from '../../../../../src/components/ramp.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {channel,smooth} from '../../../../../src/components/channel.js';
import {curveTrack} from '../../../../../src/components/curve-track.js';
export function feedbackRoute(s,t,{lead,west,relief,id='B-return',count=6,firstRise=0}){
 const wheel=trimInlet(cubeWheel({trim:true})), radius=.135, tail=.06;
 assert(Number.isInteger(count)&&count>0&&Number.isFinite(firstRise)&&firstRise>=0);
 const lift=wheel.ports.out.position[1],reach=wheel.ports.out.position[0];
 const drop=s.position[1]+count*lift-t.position[1];
 assert(drop+firstRise>.05);
  const firstDrop=firstRise?-firstRise:.025, lastDrop=.005, crossDrop=drop-firstDrop-lastDrop;
  const z=s.position[2]+lead+count*reach+radius;
  const x=t.position[0]-west-radius-tail;
  const cross=s.position[0]-radius-x-radius;
  const back=z-radius-radius-t.position[2];
  const entry=firstRise?channel({name:'Passive uphill ramp',stockProfile:'Ramp',elevation:'rise',
    points:Array.from({length:17},(_,i)=>[lead*i/16,firstRise*smooth(i/16),0]),
    dimensions:{length:lead,rise:firstRise},source:'Reversed smooth M-06 ramp candidate',
    scope:'Passive uphill transport; requires incoming kinetic energy, not a powered lift or stock qualification.'}):ramp({length:lead,drop:firstDrop});
  const parts=[relief?relieveTrackInlet(entry,relief):entry,...Array(count).fill(wheel),
    curveTrack({radius,turn:90}),ramp({length:cross,drop:crossDrop}),
    curveTrack({radius,turn:90}),straightTrack({length:back}),
    curveTrack({radius,turn:90}),straightTrack({length:west}),collar({length:tail,drop:lastDrop,offset:0})];
  const c=frameRoute(id,s,t,parts);
 return {c,count,drop};
}

export function forwardRoute(s,t,{lead,radius,relief,firstDrop,lastDrop,id='A-forward'}){
 const cross=t.position[0]-s.position[0]-2*radius;
 const tail=t.position[2]-s.position[2]-2*radius-lead;
 const drop=s.position[1]-t.position[1];
 const first=ramp({length:lead,drop:firstDrop});
 return frameRoute(id,s,t,[
   relief?relieveTrackInlet(first,relief):first,
   curveTrack({radius,turn:-90}),ramp({length:cross,drop:drop-firstDrop-lastDrop}),
   curveTrack({radius,turn:90}),ramp({length:tail,drop:lastDrop})
 ]);
}

// The three-way confluence is the existing experimental passive Y,
// not the stock T-16. Two approaches preserve the original marble.
export function mergeApproaches(a,b,{z,y,aLead,bLead,relief,bRelief=0}){
 const m=new Circuit([confluence({reverse:true}).instantiate('M',{position:[a.position[0]+.099,y,z],yaw:-Math.PI/2})]);
 const t=m.port('M','left'),v=m.port('M','right'),rad=.135,drop=.24;
 const ar=frameRoute('A-merge',a,t,[
  relieveTrackInlet(ramp({length:aLead,drop}),relief),
  ramp({length:t.position[2]-a.position[2]-aLead,drop:a.position[1]-t.position[1]-drop})
 ]);
 const br=frameRoute('B-merge',b,v,[
  relieveTrackInlet(ramp({length:bLead,drop}),bRelief),curveTrack({radius:rad,turn:90}),
  ramp({length:b.position[0]-v.position[0]-2*rad,drop:b.position[1]-v.position[1]-drop-.025}),
  curveTrack({radius:rad,turn:-90}),ramp({length:v.position[2]-b.position[2]-bLead-2*rad,drop:.025})
 ]);
 return {m,ar,br};
}
