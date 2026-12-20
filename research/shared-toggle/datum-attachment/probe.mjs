import {ferry} from './src/components/ferry.js';
import {multiply} from './src/geometry/transforms.js';
const m=ferry().physical('audit');
const r=m.bodies.find(b=>b.drive?.kind==='rotation');
const conj=q=>q.map((x,i)=>i===3?x:-x);
const rot=(q,p)=>multiply(multiply(q,[...p,0]),conj(q)).slice(0,3);
const f=id=>m.bodies.find(b=>b.id==='audit/'+id);
const tol=.5;
function depth(p,b) {
  if(b.shape.kind!=='box')throw Error('expected box');
  const offset=rot(r.rotation,p.map(x=>x/1000));
  const xyz=rot(conj(b.rotation),offset.map((x,i)=>x+r.position[i]-b.position[i]));
  const q=multiply(conj(b.rotation),r.rotation);
  const columns=[0,1,2].map(i=>rot(q,[0,1,2].map(j=>+(i===j))));
  return Math.min(...xyz.map((x,i)=>1000*(b.shape.size[i]/2-Math.abs(x))-tol*columns.reduce((s,c)=>s+Math.abs(c[i]),0)));
}
const bridge=[12,0,-27.5], cut=[0,14,-30];
const bridgeBox=depth(bridge,f('retainer')), boreOutside=bridge[0]-tol-10.5;
const trayBox=depth(cut,f('out-floor'));
function insideFlange([x,y,z]) {
  const radius=Math.hypot(x,y);
  return Math.min(radius-8.5,15-radius,z+32,-27-z);
}
const accepted=bridgeBox>0&&boreOutside>0&&trayBox<=0;
if(insideFlange(bridge)<=0||insideFlange(cut)<=0||bridgeBox<=0||boreOutside<=0||trayBox<=0)
  throw Error('predeclared witness no longer valid');
console.log(JSON.stringify({bridgeBox,boreOutside,trayBox,flangeBridgeDepth:insideFlange(bridge),
  flangeTrayDepth:insideFlange(cut),topSectorCutWitnessAbsent:cut[1]>=12,accepted,loaded:false},null,2));
