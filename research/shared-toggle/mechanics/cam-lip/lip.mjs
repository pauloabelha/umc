import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
const V=(x,y,z=0)=>({x,y,z}), Q=a=>({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)});
function trial(hz,loaded,offset,active){
 const w=new R.World(V(0,-9.81));w.timestep=1/hz;w.lengthUnit=.1;
 const carrier=w.createRigidBody(R.RigidBodyDesc.kinematicVelocityBased().setTranslation(-.060,.085,0).setLinvel(.12,0,0));
 const lip=w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(-.060,.085,0).setLinvel(.12,0,0).setGravityScale(0).setAngularDamping(2));
 const joint=w.createImpulseJoint(R.JointData.revolute(V(0,0),V(0,0),V(0,0,1)),carrier,lip,true);
 joint.setLimits(-1.35,.05);
 const door=w.createCollider(R.ColliderDesc.cuboid(.018,.0015,.013).setTranslation(.020,0,0).setFriction(.4).setDensity(250),lip);
 const tip=w.createCollider(R.ColliderDesc.ball(.004).setTranslation(.035,0,.025).setDensity(250),lip);
 const brace=w.createCollider(R.ColliderDesc.cuboid(.0015,.0015,.011).setTranslation(.035,0,.011).setDensity(250),lip);
 const cam=w.createCollider(R.ColliderDesc.cuboid(.030,.002,.007).setTranslation(.076,.067,.025).setRotation(Q(-.70)).setSensor(!active).setFriction(.02));
 const walls=[.001,.041].map(x=>w.createCollider(R.ColliderDesc.cuboid(.001,.018,.013).setTranslation(x,.020,0),carrier));
 const mb=loaded?w.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(-.060+.020+offset,.097,0).setLinvel(.12,0,0).setCcdEnabled(true)):null;
 const ball=loaded?w.createCollider(R.ColliderDesc.ball(.009).setDensity(1000).setFriction(.35).setRestitution(0),mb):null;
 const contact=(p,q)=>{let yes=false;if(p&&q)w.contactPair(p,q,m=>{yes||=m.numSolverContacts()>0});return yes;};
 const angle=()=>{const q=lip.rotation();return 2*Math.atan2(q.z,q.w)};
 let firstCam=null,lastCam=null,firstOpen=null,firstExit=null,earlyDrop=false,unexpected=false,min=0,closure=null;
 const trace=[];
 for(let i=0;i<3*hz;i++){
   lip.resetTorques(true);lip.addTorque(V(0,0,-.020*angle()),true);w.step();
   const t=(i+1)/hz,a=angle(),x=carrier.translation().x,p=mb?.translation(),bc=contact(ball,door),tc=contact(tip,cam);
   if(tc){firstCam??=t;lastCam=t}
   unexpected||=contact(door,cam)||contact(brace,cam)||walls.some(q=>contact(q,cam))||contact(ball,cam);
   if(a<-.25&&firstOpen===null)firstOpen={t,x};
   if(firstOpen&&a>-.07&&!tc)closure??={t,x};
   if(p&&p.y<.070&&x<=0)earlyDrop=true;
   if(p&&p.y<.020&&!bc&&firstExit===null)firstExit={t,x};
   min=Math.min(min,a);
   if(i%(hz/120)===0)trace.push({t,a,x,yBall:p?.y,tipContact:tc,ballContact:bc});
 }
 const pass=firstCam!==null&&firstOpen?.x>0&&closure?.t>lastCam&&Math.abs(angle())<.07&&!unexpected&&
  (!loaded||(!earlyDrop&&firstExit?.t>firstOpen?.t));
 const result={hz,loaded,offset,active,firstCam,lastCam,firstOpen,firstExit,earlyDrop,unexpected,min,closure,final:angle(),pass,trace};
 w.free();return result;
}
const rows=[];
for(const hz of [960,1920,3840])for(const active of [true,false]){
 if(process.env.LOADED==='1')for(const offset of [-.002,0,.002])rows.push(trial(hz,true,offset,active));
 else rows.push(trial(hz,false,0,active));
}
console.log(JSON.stringify(rows));
