// Frozen before execution: ten distinct launch offsets; observed actual
// downstream-port crossings or settling, not far-region labels.
import {initPhysics,createLab,DT} from './physics.mjs';
import {PITCH,RADIUS} from './catalog.mjs';
await initPhysics();
const offsets=Array.from({length:10},(_,i)=>-.09+.02*i);
const position=b=>Object.values(b.body.translation()).map(v=>v/PITCH);
function cross(a,b,{x,dir,y,z}){const d=(a[0]-x)*dir,e=(b[0]-x)*dir;if(!(d<0&&e>=0))return false;const t=-d/(e-d),yy=a[1]+t*(b[1]-a[1]),zz=a[2]+t*(b[2]-a[2]);return yy>y+.025&&yy<y+.38&&Math.abs(zz-z)<.25;}
for(const kind of ['track','m56','m18']){
 const configs=kind==='track'?[{material:'ordinary',cut:false},{material:'metal',cut:false},{material:'ordinary',cut:true},{material:'metal',cut:true}]:kind==='m56'?[{material:'ordinary',field:6},{material:'metal',field:6},{material:'metal',field:0}]:[{order:['ordinary','metal']},{order:['metal','ordinary']}];
 for(const c of configs)for(const [trial,offset] of offsets.entries()){
  const lab=createLab(kind,{brokenTrack:c.cut??false});if(c.field!==undefined)lab.field=c.field;
  const events=[],captures=[],prior=[];let feed1=lab.drop(c.material??c.order[0],.35+offset*.2,offset),feed2=null,firstSeen=false,maxTilt=0;
  const sample=()=>{for(const [i,b] of lab.balls.entries()){
   const p=position(b),prev=prior[i];if(prev){const target=kind==='m56'?[{name:'far',x:3.35,dir:1,y:2.47,z:0},{name:'near',x:-1.45,dir:-1,y:.98,z:-1.78}]:kind==='m18'?[{name:'receiver-inlet',x:3.1,dir:1,y:.48,z:0}]:[];
    for(const port of target)if(cross(prev,p,port)&&!captures.some(v=>v.ball===i&&v.port===port.name))captures.push({ball:i,port:port.name,t:lab.time});
   }prior[i]=p;
  }if(lab.body){const q=lab.body.rotation();maxTilt=Math.max(maxTilt,Math.abs(2*Math.atan2(q.z,q.w)));}};
  for(let i=0;i<8/DT;i++){if(kind==='m18'&&i===1200){firstSeen=lab.balls[0].out||captures.length>0;feed2=lab.drop(c.order[1],.35,-offset);}lab.step();sample();}
  const b=lab.balls[0],q=lab.body?.rotation(),finalTilt=q?Math.abs(2*Math.atan2(q.z,q.w)):null;
  let pass=false,reason='';
  if(kind==='track'){pass=c.cut?!b.out&&!!b.failure:b.seen&&b.out&&!b.escaped;reason=c.cut?'cut must fail capture':'settled receiver';}
  if(kind==='m56'){const expected=c.material==='metal'&&c.field>0?'far':'near';pass=captures.length===1&&captures[0].port===expected;reason='actual modeled downstream port aperture, not near/far region';}
  if(kind==='m18'){pass=feed1&&feed2&&!firstSeen&&captures.length===2&&captures.every(v=>v.t>=1200*DT)&&finalTilt<.08;reason='first retained, both cross receiver after second, empty reset';}
  console.log(JSON.stringify({kind,...c,trial,offset,pass,reason,feed1,feed2,firstSeen,finalTilt,maxTilt,captures,events:lab.events,states:lab.balls.map((b,i)=>({i,material:b.material,seen:b.seen,out:b.out,escaped:b.escaped,position:position(b)}))}));
  lab.free();
 }
}
