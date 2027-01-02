// Two route shapes for the current Guard placement; neither is a stock BOM.
// Their shapes are data over the shared frame compiler, not a second simulator.
import assert from 'node:assert/strict';
import {frameRoute} from './frame-route.mjs';
import {cubeWheel} from '../compact/wheel.mjs';
import {trimInlet,collar,relieveTrackInlet} from '../compact-room/trim.mjs';
import {ramp} from '../../../../../src/components/ramp.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {curveTrack} from '../../../../../src/components/curve-track.js';
export function feedbackRoute(s,t,{lead,west,relief,id='B-return'}){
 const wheel=trimInlet(cubeWheel({trim:true})), count=6, radius=.135, tail=.06;
 const lift=wheel.ports.out.position[1],reach=wheel.ports.out.position[0];
 const drop=s.position[1]+count*lift-t.position[1];
 assert(drop>.05);
  const firstDrop=.025, lastDrop=.005, crossDrop=drop-firstDrop-lastDrop;
  const z=s.position[2]+lead+count*reach+radius;
  const x=t.position[0]-west-radius-tail;
  const cross=s.position[0]-radius-x-radius;
  const back=z-radius-radius-t.position[2];
  const entry=ramp({length:lead,drop:firstDrop});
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
