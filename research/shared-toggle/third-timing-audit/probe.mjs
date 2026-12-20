import {connector} from './bridge.mjs';
import {ferry} from "./src/components/ferry.js";
import {yawVector,yawRotation,multiply} from "./src/geometry/transforms.js";
import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
const mode=process.argv[2];
if(!['baseline','guide','downhill'].includes(mode)) throw Error('expected baseline or guide or downhill');
const zShift=.180,pitch=(mode==='downhill'?1:-1)*Math.atan2(.055,.24);
const wrap=(e,coupled)=>{
 const read=e.circuit.bodies();
 const rocker=read.find(b=>b.id==='gate/rocker');
 const shift=(b)=>({...b,id:b.id.replace('gate/','blind/'),position:[b.position[0],b.position[1],b.position[2]+zShift]});
 const copy=read.filter(b=>b!==rocker).map(shift);
 const shaft={position:[0,0,zShift/2],rotation:[0,0,0,1],shape:{kind:'box',size:[.002,.002,zShift]},massFraction:.04};
 const resized=(arr,f,j)=>arr.map(a=>({...a,position:[a.position[0],a.position[1],a.position[2]+j],massFraction:a.massFraction*f}));
 const base={...rocker,mass:.00104,shape:{...rocker.shape,children:[...resized(rocker.shape.children,1/1.04,0),{...shaft,massFraction:.04/1.04}]}};
 const active={...base,mass:.00119,shape:{...rocker.shape,children:[...resized(rocker.shape.children,1/1.19,0),...resized(rocker.shape.children,.15/1.19,zShift),{...shaft,massFraction:.04/1.19}]}};
 const blind={...shift(rocker),mass:.00015};
 const box=(id,p,size,rotation=[0,0,0,1])=>({id,position:p,rotation,shape:{kind:'box',size},motion:'fixed',friction:.08,restitution:0});
 const q=[Math.sin(pitch/2),0,0,Math.cos(pitch/2)];
 const collector=[box('collector/floor',[.09,-.0915,.36],[.66,.004,Math.hypot(.24,.055)],q),...[-1,1].map(side=>box('collector/side'+side,[.09+side*.33,-.0715,mode==='downhill'?.36+.020*Math.tan(pitch):.36],[.003,.045,Math.hypot(.24,.055)],q))];
 const exterior=b=>{
  if(['gate/back-cheek','blind/front-cheek'].includes(b.id)){
   if(mode==='baseline')return [];
   const [x,y,z]=b.position, [w,h,d]=b.shape.size;
   const x0=x-w/2,x1=x+w/2,y0=y-h/2,y1=y+h/2;
   const l=.084,r=.096,lo=.019,hi=.031;
   const movedZ=z+(b.id.startsWith('gate/')?.0025:-.0025);
   return [[x0,l,y0,y1],[r,x1,y0,y1],[l,r,y0,lo],[l,r,hi,y1]].map(([a,bottom,c,dTop],i)=>({
     ...b,id:b.id+'/isolated-guide-'+i,position:[(a+bottom)/2,(c+dTop)/2,movedZ],shape:{kind:'box',size:[bottom-a,dTop-c,d]}
   }));
  }
  const dz=b.id==='gate/front-cheek' ? -.004 : b.id==='blind/back-cheek' ? .004 : 0;
  const [x,y,z]=b.position;
  return [{...b,position:[x,y,z+dz]}];
 };
 return {scale:1,physicalSupported:true,bodies:()=>[...read.filter(b=>b!==rocker),...copy].flatMap(exterior).concat(collector,coupled?[active]:[base,blind])};
};
const entries=[];
const yaw=-Math.PI/2, origin=[-.24650942409038544,-.11726332096338272,.480];
const place=p=>yawVector(p,yaw).map((v,i)=>v+origin[i]);
const q=yawRotation(yaw), second=[-.25024517500400545,-.05764285488009453,.681];
const mount=(id,origin)=>{const p=x=>yawVector(x,yaw).map((v,i)=>v+origin[i]);return ferry().physical(id).bodies.map(b=>({...b,position:p(b.position),rotation:multiply(q,b.rotation),...(b.drive?{drive:{...b.drive,position:p(b.drive.position),rotation:multiply(q,b.drive.rotation)}}:{})}));};
const dock=mount('dock',origin), next=mount('second',second);
const delta=second.map((x,i)=>x-origin[i]);
const third=second.map((x,i)=>x+delta[i]);
const lastDock=mount('third',third);
const extension={...connector,id:'extension/plate',position:delta};
const audit=[];
for(const arm of ['original','bare','solid','bare-off','solid-off']){
 const installed=arm.startsWith('solid'), extra=arm==='original'?[]:lastDock.concat(installed?[extension]:[]);
 if(arm.endsWith('-off'))for(let i=0;i<extra.length;i++)extra[i]={...extra[i],auditIsolate:true};
 const e=makeExperiment({component:'t-gate',initialState:'left'}), base=wrap(e,true);
 const w=await physicalWorld({...base,bodies:()=>base.bodies().concat(dock,next,extra.slice(0,lastDock.length),connector,extra.slice(lastDock.length))},{timestep:1/960});
 const ball={...e.marble,position:e.marble.position.map((x,i)=>i===2?x+zShift:x)};
 w.addMarble(ball);
 const ticks=[];
 let last=w.snapshot(ball.id), mouth=null,out=null,rotor=null,inlet=null,secondRotor=null,secondOut=null,thirdIn=null,thirdRotor=null,thirdOut=null,plane=null,maxY=-Infinity,hits={};
 for(let i=0;i<17*960;i++){
  w.step(); const cur=w.snapshot(ball.id);
  if(i<9360)ticks.push([cur.position,cur.velocity,cur.mechanisms,w.auditExtraPairs(ball.id)]);
  for(const h of w.transportContacts(ball.id)){
   if(!h)continue;
   hits[h]=(hits[h]??0)+1;
   if(h==='dock/rotor')rotor??=cur;
   if(h==='second/rotor')secondRotor??=cur;
   if(h==='third/rotor')thirdRotor??=cur;
  }
  if(!mouth&&last.position[2]<.48&&cur.position[2]>=.48&&Math.abs(cur.position[0]-.09)<.33&&cur.position[1]>-.145&&cur.position[1]<-.073)mouth=cur;
  if(mouth) {
   maxY=Math.max(maxY,cur.position[1]);
   const [x,y,z]=cur.position,crest=place([.18,.06,0]);
   if(!out&&last.position[2]<crest[2]&&z>=crest[2]&&Math.abs(x-crest[0])<=.03&&Math.abs(y-(crest[1]+.011))<=.02&&rotor) {out=cur;}
   if(last.position[2]<second[2]&&z>=second[2]){plane??=cur;if(out&&Math.abs(x-second[0])<=.03&&Math.abs(y-(second[1]+.011))<=.02)inlet??=cur;}
   if(last.position[2]<.861&&z>=.861&&inlet&&secondRotor&&inlet.time<secondRotor.time&&Math.abs(x-second[0])<=.03&&Math.abs(y-(second[1]+.071))<=.02){secondOut??=cur;}
   if(secondOut&&last.position[2]<third[2]&&z>=third[2]&&Math.abs(x-third[0])<=.03&&Math.abs(y-third[1]-.011)<=.02)thirdIn??=cur;
   if(thirdIn&&thirdRotor&&thirdIn.time<thirdRotor.time&&last.position[2]<third[2]+.18&&z>=third[2]+.18&&Math.abs(x-third[0])<=.03&&Math.abs(y-third[1]-.071)<=.02){thirdOut=cur;break;}
  }
  last=cur;
  if(cur.position[1]<-.5)break;
 }
 audit.push(ticks);
 w.dispose();entries.push({arm,installed,mouth,rotor,out,plane,inlet,secondRotor,secondOut,thirdIn,thirdRotor,thirdOut,maxY,hits,last});
}
const diagnostics=audit.map((ticks,j)=>{
 const first=ticks.findIndex((x,i)=>JSON.stringify(x.slice(0,3))!==JSON.stringify(audit[0][i].slice(0,3)));
 const firstPairs={};
 for(const [i,t] of ticks.entries())for(const [a,b,m,p] of t[3]){
   const key=a+' vs '+b;
   const rec=firstPairs[key]??={manifold:null,solver:null};
   if(m&&rec.manifold===null)rec.manifold=i+1;
   if(p&&rec.solver===null)rec.solver=i+1;
 }
 return {arm:entries[j].arm,firstDifferenceTick:first<0?null:first+1,
  baseline:first<0?null:audit[0][first].slice(0,3),observed:first<0?null:ticks[first].slice(0,3),firstPairs};
});
console.log(JSON.stringify({origin,second,third,yaw,entries,diagnostics},null,2));
