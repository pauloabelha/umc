import R from '@dimforge/rapier3d-compat';
await R.init();
const clamp = x => Math.max(0,Math.min(1,x));
const ease = x => clamp(x)**2*(3-2*clamp(x));
const height = p => .205*(ease((p-.4)/2)-ease((p-3.6)/1.5));
const box = ([a,b,c],[x,y,z]) =>
  R.ColliderDesc.cuboid(a,b,c).setTranslation(x,y,z).setFriction(.35);
const parts=[
  [[.019,.015,.002],[0,.014,-.012]],
  [[.003,.025,.002],[0,-.025,-.012]],
  [[.029,.002,.002],[.027,-.049,-.012]],
  [[.003,.038,.003],[.055,-.012,-.012]],
  [[.007,.003,.003],[.055,.026,-.012]],
];
function positiveImpulse(w,a,b,upward=false) {
  let value=0;
  w.contactPair(a,b,m=>{
    if(upward && Math.abs(m.normal().y)<.8)return;
    for(let j=0;j<m.numContacts();j++)
      value+=Math.max(0,m.contactImpulse(j));
  });
  return value;
}

function run(hz,arrival,mode) {
  const w=new R.World({x:0,y:-9.81,z:0});
  w.timestep=1/hz;
  w.integrationParameters.lengthUnit=.06;
  try {
    const frame=w.createRigidBody(R.RigidBodyDesc.fixed());
    const slider=w.createRigidBody(
      R.RigidBodyDesc.dynamic().setCanSleep(false).setTranslation(0,-.041,0));
    const [barrier,,,,follower]=parts.map(([half,pos],i)=>
      w.createCollider(box(half,pos).setDensity(65)
        .setSensor(i===0&&mode==='barrier-cut'),slider));
    const spring=w.createImpulseJoint(R.JointData.prismatic(
      {x:0,y:0,z:0},{x:0,y:0,z:0},{x:0,y:1,z:0}),frame,slider,true);
    spring.setLimits(-.058,.001);
    spring.configureMotorModel(R.MotorModel.AccelerationBased);
    spring.configureMotorPosition(.013,2400,45);
    const tray=w.createRigidBody(R.RigidBodyDesc.kinematicPositionBased());
    const pad=w.createCollider(box([.007,.003,.004],[.055,-.009,-.012])
      .setSensor(mode==='pad-cut'),tray);
    const floor=w.createCollider(box([.019,.003,.034],[0,-.008,.065])
      .setSensor(mode==='tray-cut'),tray);
    for(const x of [-.017,.017])w.createCollider(box([.002,.018,.034],[x,.010,.065]),tray);
    w.createCollider(box([.019,.018,.002],[0,.010,.098]),tray);
    for(const [z,half] of [[-.052,.037],[.011,.020]])w.createCollider(
      box([.023,.003,half],[0,-.003-.11*(z+.012),z])
        .setRotation({x:Math.sin(.055),y:0,z:0,w:Math.cos(.055)}));
    for(const x of [-.022,.022])w.createCollider(box([.002,.022,.060],[x,.009,-.028]));
    const at=Math.round(arrival*hz);
    const crossings=[];
    let ball,collider,zBefore,lastPad=null,firstBlock=null,firstSupport=null,
      firstRide=null,minBallY=Infinity;
    for(let i=1;i<=Math.round(7.1*hz);i++) {
      if(i===at) {
        ball=w.createRigidBody(R.RigidBodyDesc.dynamic().setCcdEnabled(true)
          .setTranslation(0,.019,-.078));
        collider=w.createCollider(R.ColliderDesc.ball(.011).setMass(.005).setFriction(.45),ball);
        ball.setLinvel({x:0,y:0,z:.22},true);
        zBefore=ball.translation().z;
      }
      const t=i/hz, h=height(t%5.5);
      tray.setNextKinematicTranslation({x:0,y:h,z:0});
      w.step();
      const gate=slider.translation().y;
      const padImpulse=positiveImpulse(w,pad,follower);
      if(padImpulse>1e-7)lastPad={t,h,gate,impulse:padImpulse};
      if(!ball)continue;
      const {x,y,z}=ball.translation();
      const receipt={t,h,gate,x,y,z};
      minBallY=Math.min(minBallY,y);
      const block=positiveImpulse(w,collider,barrier);
      if(block>1e-7)firstBlock??={...receipt,impulse:block};
      const support=positiveImpulse(w,collider,floor,true);
      if(support>1e-7) {
        firstSupport??={...receipt,impulse:support};
        if(h>=.05)firstRide??={...receipt,impulse:support};
      }
      if(zBefore<.041&&z>=.041&&ball.linvel().z>0)crossings.push({...receipt,lastPad});
      zBefore=z;
    }
    const entry=crossings[0],late=arrival>=.55;
    const passed=Boolean(entry&&crossings.length===1&&entry.h<=.010&&entry.t<=6.25
      && entry.lastPad&&firstSupport&&firstSupport.h<=.010&&firstSupport.t<=6.25
      && firstRide&&minBallY>=-.030&&(!late||(firstBlock&&entry.t>=5)));
    return {hz,arrival,mode,passed,firstBlock,crossings,firstSupport,firstRide,minBallY,
      final:ball.translation()};
  } finally { w.free(); }
}
const rows=[960,1920].flatMap(hz=>[.05,.30,.55,4.60].flatMap(arrival=>
  ['solid','pad-cut','barrier-cut','tray-cut'].map(mode=>run(hz,arrival,mode))));
console.log(JSON.stringify(rows,null,2));
