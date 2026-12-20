import {ferry} from './src/components/ferry.js';
import {multiply} from './src/geometry/transforms.js';

const {bodies}=ferry().physical('trial');
const r=bodies.find(x=>x.drive?.kind==='rotation');
const plate=bodies.find(x=>x.id==='trial/retainer');
const inverse=q=>q.map((x,i)=>i===3?x:-x);
const rotate=(q,p)=>multiply(multiply(q,[...p,0]),inverse(q)).slice(0,3);
const local=rotate(inverse(r.rotation),plate.position.map((p,i)=>p-r.position[i])).map(x=>x*1000);
const size=plate.shape.size.map(x=>x*1000);
const almost=(a,b)=>Math.abs(a-b)<1e-8;
if(!plate.rotation.every((x,i)=>almost(x,r.rotation[i]))||
   !local.every((x,i)=>almost(x,[0,-28,-24][i]))||
   !size.every((x,i)=>almost(x,[160,92,8][i]))) throw Error('Unexpected plate geometry');
const endZ=Math.min(...r.shape.children.map(c=>{
 if(c.shape.kind!=='box'||![0,1].every(i=>almost(c.rotation[i],0)))throw Error('Need axial box');
 return (c.position[2]-c.shape.size[2]/2)*1000;
}));
const stock={x0:-80,x1:80,y0:-74,y1:18,z0:-28,z1:-20};
function bore(a){
 return [[stock.x0,-a,stock.y0,stock.y1],[a,stock.x1,stock.y0,stock.y1],
 [-a,a,stock.y0,-a],[-a,a,a,stock.y1]].map(([x0,x1,y0,y1])=>({
  center:[(x0+x1)/2,(y0+y1)/2,-24],size:[x1-x0,y1-y0,8]}));
}
const half=9, bearing=8, shift=.5, face=.5;
const bearingSideGap=half-face-bearing-shift;
const rotorBearingAxialGap=endZ-(-20+shift);
const maxBoreWidth=2*(half+face);
const worstConditionalPocketGap=39-shift*Math.SQRT2-11-(half+face)*Math.SQRT2;
const result={railsMM:bore(half),rotorChildren:r.shape.children.length,bearingSideGap,rotorBearingAxialGap,maxBoreWidth,
 worstConditionalPocketGap,negative:{sealedBearingWitnessDepth:4-shift,wideNominalBallGap:24-22},loadedTrial:false};
if(bearingSideGap<0||rotorBearingAxialGap<=0||maxBoreWidth>=22||worstConditionalPocketGap<=0)throw Error(JSON.stringify(result));
if(bearingSideGap===0)console.log(JSON.stringify({...result,accepted:false,reason:'No positive bearing-side clearance across frozen tolerance'},null,2));
else console.log(JSON.stringify({...result,accepted:true},null,2));
