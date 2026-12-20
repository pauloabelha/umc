import {makeExperiment} from './src/simulator/catalog.js';
import {physicalWorld} from './src/backends/physical.js';
const mode=process.argv[2];
const dx=Number(process.argv[4]??0), vz=Number(process.argv[5]??0);
if(![-.001,0,.001].includes(dx)||![0,.05,.10].includes(vz))throw Error('invalid locked screen');
const velocity=[0,0,vz];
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
const rows=[], hold=process.argv[3]==='hold';
async function trial(initial,coupled,word){
 const e=makeExperiment({component:'t-gate',initialState:initial}), w=await physicalWorld(wrap(e,coupled),{timestep:1/960});
 const angle=(s,id='gate/rocker')=>{const q=s.mechanisms.find(m=>m.id===id).rotation;return 2*Math.atan2(q[2],q[3])};
 for(let n=0;n<word.length;n++){
  const isBlind=word[n]==='B';
  const position=e.marble.position.map((x,i)=>i===0?x+dx:i===2&&isBlind?x+zShift:x);
  let p;
  if(n===0){w.addMarble({...e.marble,position,velocity});p=w.snapshot(e.marble.id);}
  else p=w.releaseMarble(e.marble.id,position,velocity);
  e.resetObservation(p.time);
  const start=p.time,old=angle(p)>0?'right':'left', expected=old;
  let latchHits=0,collectorHits=0,lastLatch=null,firstCollector=null,result=null,maxZ=p.position[2],minY=p.position[1];
  for(let i=0;i<960*5;i++){
   w.step();const c=w.snapshot(e.marble.id),hits=w.transportContacts(e.marble.id);
   if(hits.includes(isBlind&&!coupled?'blind/rocker':'gate/rocker')){latchHits++;lastLatch=c.time;}
   if(hits.includes('collector/floor')){firstCollector??=c.time;collectorHits++}
   maxZ=Math.max(maxZ,c.position[2]);minY=Math.min(minY,c.position[1]);
   if(!isBlind)result=e.observe(p,c);
   else if(p.position[2]<.48&&c.position[2]>=.48&&Math.abs(c.position[0]-.09)<.33&&c.position[1]>-.145&&c.position[1]<-.073)result={status:'exited',output:'blind',...c};
   else if(c.position[1]<-.3)result={status:'escaped',...c};
   p=c;if(result)break;
  }
  const newState=angle(p)>0?'right':'left';
  const pass=result?.status==='exited'&&result.output===(isBlind?'blind':expected)&&latchHits>0&&lastLatch<p.time&&
   (!isBlind||collectorHits>0&&firstCollector>lastLatch)&&((old!==newState)===(!isBlind||coupled));
  rows.push({initial,coupled,word,n,isBlind,old,newState,result,start,final:p,latchHits,collectorHits,lastLatch,firstCollector,maxZ,minY,pass});
  if(!pass)break;
  if (hold && isBlind) {
    let angleErr=0, contactTicks=0;
    for (let i=0; i<960*3; i++){
      w.step(); const f=w.snapshot(e.marble.id);
      angleErr=Math.max(angleErr,Math.abs(angle(f)-(newState==='right'?.4:-.4)));
      contactTicks+=Number(w.transportContacts(e.marble.id).some(id=>id?.endsWith('/rocker')));
    }
    rows.at(-1).hold={angleErr,contactTicks,pass:angleErr<=.02&&contactTicks===0};
  }
 }
 w.dispose();
}
const empty=[];
for(const initial of ['left','right']){
 const e=makeExperiment({component:'t-gate',initialState:initial});
 const w=await physicalWorld(wrap(e,true),{timestep:1/960});
 const sign=initial==='left'?1:-1, hits=new Set(); let min=Infinity,max=-Infinity;
 for(let i=0;i<960;i++){
  w.auditFixtureTorque('gate/rocker',sign*.001);
  w.step();
  const a=w.auditMechanismAngle('gate/rocker');min=Math.min(min,a);max=Math.max(max,a);
  for(const h of w.auditMechanismContacts('gate/rocker'))if(h)hits.add(h);
 }
 empty.push({initial,min,max,hits:[...hits],pass:min<-.39&&max>.39&&!hits.size});
 w.dispose();
}
if(empty.every(a=>a.pass)){
 for(const initial of ['left','right'])for(const coupled of [true,false])await trial(initial,coupled,'RRRRRRRR');
}
const branchPass=rows.length===32&&rows.every(a=>a.pass);
if(hold && branchPass)for(const initial of ['left','right'])for(const coupled of [true,false])await trial(initial,coupled,'B');
if(!hold && branchPass)for(const initial of ['left','right'])for(const coupled of [true,false])for(const word of ['BR','BBR'])await trial(initial,coupled,word);
console.log(JSON.stringify({empty,branchPass,rows},null,2));
