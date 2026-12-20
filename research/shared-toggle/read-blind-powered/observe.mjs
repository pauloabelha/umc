import {readFileSync} from 'node:fs';
import {physicalWorld} from './src/backends/physical.js';
const {source,mounted,route,origin,crest,target,release}=JSON.parse(readFileSync(process.argv[2],'utf8'));
const old=JSON.parse(readFileSync(process.argv[3],'utf8')).readToBlind.find(r=>r.initial==='left').outlet;
const norm=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
const sub=(a,b)=>a.map((x,i)=>x-b[i]);
const inside=(a,b,datum,axis,left,right,bottom,top)=>{
  const p=sub(a.position,datum),q=sub(b.position,datum);
  const A=norm(p,axis), B=norm(q,axis);
  if(!(A<0&&B>=0&&norm(b.velocity,axis)>0))return null;
  const ds=p.map((x,i)=>x-A*(q[i]-x)/(B-A));
  const side=Math.abs(norm(ds,[axis[2],0,-axis[0]]));
  return side>left&&side<right&&ds[1]>bottom&&ds[1]<top ?
    {time:b.time,bracket:[a.time,b.time],offset:ds,velocity:b.velocity}:null;
};
const state=s=>s.mechanisms.find(m=>m.id==='gate/rocker').rotation[2]>0?'right':'left';
const cases=[];
for(const cut of [false,true]){
  const bodies=[...source,...mounted.filter(b=>!(cut&&b.id.endsWith('/rotor'))),route.body];
  const world=await physicalWorld({scale:1,physicalSupported:true,bodies:()=>bodies},{timestep:1/960});
  let r=null,rotor=null,liftExit=null,b=null,bHinge=null,bExit=null,hold=null,phase=null,last=null,stamps=[],touches={};
  try {
    world.addMarble(release); let before=world.snapshot(release.id);
    if(state(before)!=='left')throw Error('Expected initial left');
    for(let k=1;k<=15*960;k++){
      world.step();
      const now=world.snapshot(release.id), s=state(now);
      if(now.id!==release.id)throw Error('Marble identity changed');
      const contacts=world.transportContacts(now.id);
      if(k%48===0)stamps.push({t:now.time,p:now.position,v:now.velocity,state:s});
      for(const id of contacts.filter(Boolean)) {
        (touches[id]??={first:now.time,last:null,count:0}).last=now.time;
        touches[id].count++;
      }
      if(!r){
        const hit=inside(before,now,[0,0,.09],[-1,0,0],-1,.018,.004,.035);
        if(hit)r={...hit,position:now.position,state:s};
      }else{
        if(!rotor&&contacts.includes('read-lift/rotor'))rotor={t:now.time,position:now.position,state:s};
        if(rotor&&!liftExit){
          const hit=inside(before,now,crest,[-1,0,0],-1,.025,.004,.035);
          if(hit)liftExit={...hit,position:now.position,state:s};
        }
        if(!b){
          const hit=inside(before,now,target,[0,0,1],-1,.015,.004,.025);
          if(hit)b={...hit,position:now.position,state:s};
        }
        if(b&&!bHinge&&contacts.includes('gate/rocker'))bHinge={t:now.time,position:now.position,state:s};
        if(b&&!bExit){
          const hit=inside(before,now,[.09,-.117,.48],[0,0,1],-1,.33,-.028,.044);
          if(hit){bExit={...hit,position:now.position,state:s};phase=k;}
        }
      }
      if(phase!==null&&k<=phase+240&&s!=='left')hold=false;
      if(phase!==null&&k===phase+240){hold=hold!==false&&s==='left';last=now;break;}
      last=now; before=now;
      if(!bExit&&now.position[1]<-.65)break;
    }
    const originalRead=!!r&&r.state==='right'&&Math.abs(r.time-old.time)<=.001&&
      r.position.every((x,i)=>Math.abs(x-old.position[i])<=.0005);
    const exactOrder=r&&rotor&&liftExit&&b&&bHinge&&bExit&&
      r.time<rotor.t&&rotor.t<liftExit.time&&liftExit.time<b.time&&b.time<bHinge.t&&bHinge.t<bExit.time;
    const pass=originalRead&&(cut?!rotor&&!liftExit&&!b&&!bHinge&&!bExit&&last.position[1]<-.65:
      !!exactOrder&&rotor.state==='right'&&liftExit.state==='right'&&b.state==='right'&&bExit.state==='left'&&hold===true);
    cases.push({cut,pass:!!pass,originalRead,origin,r,rotor,liftExit,b,bHinge,bExit,hold,last,touches,stamps});
  }finally{world.dispose();}
}
console.log(JSON.stringify(cases,null,2));
