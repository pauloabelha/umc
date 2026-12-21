import {channel} from './src/components/channel.js';

// One ferry, same two-port gate. The upper outward route passes around the
// read gate, then threads the 180 mm inter-inlet space from the east.
// The short final neck is 34 mm inside width, not the standard 60 mm.
// This is fixture metrology, not integer semantic placement.
export function ribbon(crest,target) {
  const [x,h,z]=crest,[a,b,c]=target,r=.06,n=16, points=[[...crest]], throat=[];
  const p=(x,y,z, narrow=false)=>{points.push([x,y,z]);throat.push(narrow);};
  throat.push(false);
  const quarter=(cx,cz,radius,from,to,narrow=false,height=()=>h)=>{
    for(let i=1;i<=n;i++){
      const t=from+(to-from)*i/n;
      p(cx+radius*Math.cos(t),height(i/n),cz+radius*Math.sin(t),narrow);
    }
  };
  p(x-.012,h,z);
  p(x-.060,h,z);
  quarter(x-.060,z-r,r,Math.PI/2,Math.PI);
  p(x-.120,h,z-.180);
  quarter(x-.060,z-.180,r,Math.PI,3*Math.PI/2);
  // Downhill half of the sag: smoothstep over the first 240 mm of
  // the long eastbound straight; do not tilt any gate or ferry.
  const dip=.012, smooth=t=>t*t*(3-2*t), low=h-dip;
  for(let i=1;i<=12;i++){
    const t=i/12;
    p(x-.060+.240*t,h-dip*smooth(t),z-.240);
  }
  p(.32,low,z-.240);
  quarter(.32,z-.180,r,-Math.PI/2,0,false,()=>low);
  const between=.141;
  p(.38,low,between-r-.10);
  // The recovery is one smooth 244 mm section: 100 mm before the
  // outside quarter turn, its 94 mm arc, then 50 mm before the neck.
  const arc=Math.PI*r/2, recovery=.15+arc;
  const recover=distance=>low+dip*smooth(distance/recovery);
  for(let i=1;i<=8;i++){
    const length=.10*i/8;
    p(.38,recover(length),between-r-.10+length);
  }
  quarter(.32,between-r,r,0,Math.PI/2,false,t=>recover(.10+arc*t));
  for(let i=1;i<=6;i++){
    const length=.05*i/6;
    p(.32-length,recover(.10+arc+length),between);
  }
  p(.23,h,between,true);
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
