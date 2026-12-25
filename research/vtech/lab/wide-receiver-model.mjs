// Diagnostic CUSTOM geometry, not a stock VTech claim.
// The original MergeTrack has 60 mm inlet separation but 70 mm outside
// channel width. This explicit proposed receiver changes that separation;
// it is used to test whether the routing obstruction is caused by fan-in.
import {Component} from '../../../src/component.js';
import {TRACK_FRICTION} from '../../../src/materials.js';
import {yawRotation} from '../../../src/geometry/transforms.js';
export function wideReceiverModel({expectedDuration=1}={}){
 const length=.30,halfSeparation=.09,halfMouth=.035,outputOffset=.03,wall=.004;
 const port=(direction,position,normal)=>({direction,position,normal,up:[0,1,0]});
 return new Component({name:'WideReceiverPrototype',elevation:'fall',expectedDuration,
  ports:{left:port('input',[0,.06,halfSeparation],[-1,0,0]),right:port('input',[0,.06,-halfSeparation],[-1,0,0]),out:port('output',[length,0,outputOffset],[1,0,0])},
  evidence:{status:'prototype-custom-not-stock',scope:'Custom diagnostic gravity receiver, separate inlet spacing 180 mm; no manufacturer part equivalence, fabrication, support, or trial claim.',
   dimensions:{length,inletSeparation:2*halfSeparation,drop:.06,width:.07}},
  semantic({input,marble}){if(!['left','right'].includes(input)||!marble?.id)throw Error('Invalid receiver input');return {output:'out',marble:structuredClone(marble)};},
  physical(id){
   const bodies=[],pitch=Math.atan2(.06,length),color='#258bd6';
   // Sloped receiving floor spans both mouths. Tapering wall surfaces use
   // the same geometric endpoints as the declared entry/outlet frames.
   const body=(name,position,size,rotation)=>bodies.push({id:id+'/'+name,motion:'fixed',position,rotation,shape:{kind:'box',size},color,friction:TRACK_FRICTION,restitution:0});
   body('floor',[length/2,.03-.002,0],[Math.hypot(length,.06),.004,2*(halfSeparation+halfMouth)],[0,0,-Math.sin(pitch/2),Math.cos(pitch/2)]);
   for(const sign of [-1,1]){
    const start=sign*(halfSeparation+halfMouth),end=outputOffset+sign*halfMouth,delta=end-start;
    // mesh wall polygon with exact end heights and taper; no floating riser.
    const vertices=[],indices=[];for(const [x,y,z] of [[0,.06,start],[length,0,end]])for(const [h,t] of [[0,-wall/2],[0,wall/2],[.05,wall/2],[.05,-wall/2]])vertices.push(x,y+h,z+t);
    for(const [a,b,c,d] of [[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]])indices.push(a,b,c,a,c,d);
    bodies.push({id:id+'/wall-'+sign,motion:'fixed',position:[0,0,0],rotation:[0,0,0,1],shape:{kind:'trimesh',vertices,indices},color,friction:TRACK_FRICTION,restitution:0});
   }
   return {bodies};
  }});
}
