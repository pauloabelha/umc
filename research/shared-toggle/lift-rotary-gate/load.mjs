import R from '@dimforge/rapier3d-compat';
await R.init();
const ease=x=>{const q=Math.max(0,Math.min(1,x));return q*q*(3-2*q);};
const height=p=>.205*(ease((p-.4)/2)-ease((p-3.6)/1.5));
const hingeY=.032, hingeZ=-.012, reach=.007, pinR=.0015;
const swing=80*Math.PI/180;
const cub=(a,b,c,x,y,z)=>R.ColliderDesc.cuboid(a,b,c).setTranslation(x,y,z);
function impulse(w,a,b) {
  let sum=0;
  w.contactPair(a,b,m=>{for(let i=0;i<m.numContacts();i++)sum+=Math.max(0,m.contactImpulse(i));});
  return sum;
}
function run(hz,cut,light,iters) {
  const w=new R.World({x:0,y:-9.81,z:0});
  w.timestep=1/hz;
  w.numSolverIterations=iters;
  w.integrationParameters.lengthUnit=.06;
  try {
    const frame=w.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(0,hingeY,hingeZ));
    const paddle=w.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false)
      .setTranslation(0,hingeY,hingeZ));
    const blade=w.createCollider(cub(.018,.014,.0013,0,-.014,0).setDensity(65),paddle);
    const shaft=w.createCollider(cub(.026,.001,.001,.023,0,0).setDensity(65),paddle);
    const arm=w.createCollider(cub(.001,.0005,.0035,.048,0,.0035).setDensity(65),paddle);
    const pin=w.createCollider(R.ColliderDesc.ball(pinR).setTranslation(.055,0,reach)
      .setDensity(65).setFriction(.15),paddle);
    const joint=w.createImpulseJoint(R.JointData.revolute({x:0,y:0,z:0},{x:0,y:0,z:0},
      {x:1,y:0,z:0}),frame,paddle,true);
    joint.setLimits(0,1.45);
    joint.configureMotorModel(R.MotorModel.AccelerationBased);
    joint.configureMotorPosition(0,light?110:1100,light?12:35);
    const tray=w.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(0,.205,0));
    const base=hingeY-reach*Math.sin(swing)+pinR;
    const half=.013;
    const pad=w.createCollider(cub(.003,half,.005,.055,base+half,hingeZ+.005)
      .setFriction(.15).setSensor(cut),tray);
    const rails=[];
    for(const [z,half]of [[-.052,.037],[.011,.020]])rails.push(w.createCollider(
      cub(.023,.003,half,0,-.003-.11*(z+.012),z)
        .setRotation({x:Math.sin(.055),y:0,z:0,w:Math.cos(.055)})));
    for(const x of [-.022,.022])rails.push(w.createCollider(cub(.002, .020,.060,x, .007,-.028)));
    const visits=[{dockMin:Infinity,awayMax:-Infinity,padOnDescent:0},
      {dockMin:Infinity,awayMax:-Infinity,padOnDescent:0}];
    const guidePairs={}, samples=[];
    let maximumGuideImpulse=0,peakPadImpulse=0,firstAbove=null,firstAfter=null;
    for(let i=1;i<=11*hz;i++) {
      const t=i/hz,p=(t+3.6)%5.5,h=height(p);
      tray.setNextKinematicTranslation({x:0,y:h,z:0});
      w.step();
      const q=paddle.rotation(), angle=2*Math.atan2(q.x,q.w);
      const bottom=paddle.translation().y-.014*Math.cos(angle)
        -.014*Math.abs(Math.cos(angle))-.0013*Math.abs(Math.sin(angle));
      const push=impulse(w,pad,pin);
      for(const [j,a] of [blade,shaft,arm,pin].entries())
        for(const [k,b] of rails.entries()) {
          const force=impulse(w,a,b), pair=j+':'+k;
          if(force>0)guidePairs[pair]=Math.max(guidePairs[pair]??0,force);
          maximumGuideImpulse=Math.max(maximumGuideImpulse,force);
        }
      peakPadImpulse=Math.max(peakPadImpulse,push);
      if(t>=1.15&&t<=1.75&&i%(hz/80)===0) {
        const pos=pin.translation();
        samples.push({t,h,angle,bottom,impulse:push,pinY:pos.y,pinZ:pos.z,
          pinX:pos.x,under:pos.y+pinR<=base+h,above:pos.y-pinR>=base+h+2*half});
      }
      const visit=Math.min(1,Math.floor((i-1)/(5.5*hz)));
      if(h>=.010&&p>=.4&&p<2.4)firstAbove??={t,h,angle,bottom};
      if(h>=.010&&p>=3.6&&p<5.1&&h<.011)firstAfter??={t,h,angle,bottom};
      if(visit<2) {
        if(p<.39 || p>=5.1)visits[visit].dockMin=Math.min(visits[visit].dockMin,bottom);
        if(h>=.010)visits[visit].awayMax=Math.max(visits[visit].awayMax,bottom);
        if(p>=3.6)visits[visit].padOnDescent=Math.max(visits[visit].padOnDescent,push);
      }
    }
    const passed=maximumGuideImpulse<=1e-7&&visits.every(v=>v.awayMax<=.009
      &&(cut?v.dockMin<=.009&&v.padOnDescent<=1e-7:v.dockMin>=.023&&v.padOnDescent>1e-7));
    return {hz,cut,light,iters,guidePairs,passed,samples,visits,maximumGuideImpulse,peakPadImpulse,firstAbove,firstAfter};
  } finally {w.free();}
}
console.log(JSON.stringify([960,1920].flatMap(hz=>[4,16].flatMap(iters=>[false,true].flatMap(light=>[false,true].map(cut=>run(hz,cut,light,iters))))),null,2));
