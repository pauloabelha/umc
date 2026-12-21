import {channel} from './src/components/channel.js';

// One ferry, same two-port gate. The upper outward route passes around the
// read gate, then threads the 180 mm inter-inlet space from the east.
// The short final neck is 34 mm inside width, not the standard 60 mm.
// This is fixture metrology, not integer semantic placement.
export function ribbon(crest,target) {
  const [x,h,z]=crest,[a,b,c]=target,r=.06,n=16, points=[[...crest]], throat=[];
  const p=(x,y,z, narrow=false)=>{points.push([x,y,z]);throat.push(narrow);};
  throat.push(false);
  const quarter=(cx,cz,radius,from,to,narrow=false)=>{
    for(let i=1;i<=n;i++){
      const t=from+(to-from)*i/n;
      p(cx+radius*Math.cos(t),h,cz+radius*Math.sin(t),narrow);
    }
  };
  p(x-.012,h,z);
  p(x-.060,h,z);
  quarter(x-.060,z-r,r,Math.PI/2,Math.PI);
  // Same radius and same plate elevation as D; remove open-corridor
  // straight length before the final neck, rather than borrow height.
  const southZ=z-.080, eastX=.25;
  p(x-.120,h,southZ);
  quarter(x-.060,southZ,r,Math.PI,3*Math.PI/2);
  p(eastX,h,southZ-r);
  quarter(eastX,southZ,r,-Math.PI/2,0);
  const between=.141;
  p(eastX+r,h,between-r);
  quarter(eastX,between-r,r,0,Math.PI/2);
  p(.205,h,between,true);
  const bend=.029;
  p(a+bend,h,between,true);
  quarter(a+bend,between+bend,bend,-Math.PI/2,-Math.PI,true);
  p(a,b,c-.001,true);
  const geometry=channel({name:'Read-to-blind return',points,width:.062,wallHeight:.030,thickness:.004});
  const out=geometry.physical('read-return').bodies[0];
  const {collisionShape,...body}=out;
  const vertices=body.shape.vertices.map((v,i)=>{
    const point=Math.floor(i/24);
    if(point===0&&i%3===2)return points[0][2]+(v-points[0][2])*(.0335/.035);
    if(!throat[point])return v;
    const coord=i%3, q=points[point][coord];
    // In a section only its two local lateral components are narrowed.
    if(coord===1)return v;
    if(Math.abs(v-q)<1e-15)return v;
    const section=body.shape.vertices.slice(i-i%3,i-i%3+3);
    const distance=Math.hypot(section[0]-points[point][0],section[2]-points[point][2]);
    return q+(v-q)*(distance>.032?.021/.035:.017/.031);
  });
  // The first lip is a floor only; the unchanged ferry walls occupy this
  // connector zone. Lift and gate mating plane datums remain frozen.
  const indices=body.shape.indices.filter((_,i)=>i>=48||[0,4].includes(Math.floor(i/6)));
  return {body:{...body,shape:{...body.shape,vertices,indices}},points,relieved:true};
}
