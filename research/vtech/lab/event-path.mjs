// Only source-model channel centerlines whose endpoints agree with the
// actual event are animated. Do NOT use FerryElevator.evidence.path (it is
// merely a port chord), or invent trajectories inside toggle/funnel.
import {yawVector,add} from '../../../src/geometry/transforms.js';
const eq=(a,b)=>a.every((x,i)=>Math.abs(x-b[i])<1e-8);
export function eventPath(part,event){
 if(part.id!==event.component)throw Error('Event/part mismatch');
 let points;
 if(part.name==='StraightTrack')points=[event.entryFrame.position,event.exitFrame.position];
 else if(['Curve90','Ramp','B01 Straight support — model'].includes(part.name)||part.name.startsWith('T10')){
  if(!Array.isArray(part.evidence.path))return null;
  points=part.evidence.path.map(p=>add(part.position,yawVector(p,part.yaw)));
 }else return null;
 if(points.length<2||!eq(points[0],event.entryFrame.position)||!eq(points.at(-1),event.exitFrame.position))throw Error('Source path/event endpoints disagree '+part.id);
 return points;
}
export function atFraction(path,f){
 if(!path||f<0||f>1)throw Error('Invalid interpolation');
 const lens=path.slice(1).map((v,i)=>Math.hypot(...v.map((x,j)=>x-path[i][j]))),total=lens.reduce((a,b)=>a+b,0);
 let d=f*total;for(let i=0;i<lens.length;i++){if(d<=lens[i]||i===lens.length-1){const t=lens[i]?Math.min(1,d/lens[i]):0;return path[i].map((x,j)=>x+t*(path[i+1][j]-x));}d-=lens[i];}
 throw Error('Empty path');
}
