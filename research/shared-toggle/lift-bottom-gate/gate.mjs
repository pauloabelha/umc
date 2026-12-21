import R from '@dimforge/rapier3d-compat';
await R.init();
const ease = v => { const x = Math.min(1, Math.max(0,v)); return x*x*(3-2*x); };
const height = phase => .205*(ease((phase-.4)/2)-ease((phase-3.6)/1.5));
const cub = (a,b,c,x,y,z) => R.ColliderDesc.cuboid(a,b,c).setTranslation(x,y,z).setFriction(.35);
const stamp = (tick,hz,h,b,g) => ({tick,t:tick/hz,h,ball:b.translation(),gate:g.translation().y});

function simulate(hz,arrival,mode) {
  const world = new R.World({x:0,y:-9.81,z:0});
  world.timestep = 1/hz;
  try {
    const anchor = world.createRigidBody(R.RigidBodyDesc.fixed());
    const gate = world.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false).setTranslation(0,-.041,0));
    const barrier = world.createCollider(cub(.019,.015,.002,0,.014,-.012).setDensity(65)
      .setSensor(mode==='barrier-sensor'),gate);
    const follower = world.createCollider(cub(.013,.003,.003,.034,.026,-.012).setDensity(65),gate);
    const spring = world.createImpulseJoint(R.JointData.prismatic({x:0,y:0,z:0},{x:0,y:0,z:0},
      {x:0,y:1,z:0}),anchor,gate,true);
    spring.setLimits(-.058,.001);
    spring.configureMotorModel(R.MotorModel.AccelerationBased);
    spring.configureMotorPosition(0,2400,45);
    const lift = world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased());
    const pad = world.createCollider(cub(.014,.003,.004,.034,-.009,-.012)
      .setSensor(mode==='pad-sensor'),lift);
    const slope=.11;
    for(const [z,half] of [[-.052,.037],[.030,.039]]){
      world.createCollider(cub(.023,.003,half,0,-.003-slope*(z+.012),z)
        .setRotation({x:Math.sin(.055),y:0,z:0,w:Math.cos(.055)}));
    }
    for(const x of [-.022,.022])world.createCollider(cub(.002,.022,.081,x,.009,-.01));
    let b,c,previous,barrierFirst=null,padFirst=null,lastPad=null;
    const crossings=[];
    let maxClosed=-Infinity, minGate=0;
    const at=Math.max(1,Math.round(arrival*hz));
    for(let i=1;i<=Math.round(6.25*hz);i++){
      if(i===at){
        b=world.createRigidBody(R.RigidBodyDesc.dynamic().setCcdEnabled(true).setTranslation(0,.019,-.078));
        c=world.createCollider(R.ColliderDesc.ball(.011).setMass(.005).setFriction(.45),b);
        b.setLinvel({x:0,y:0,z:.22},true);
        previous=b.translation().z;
      }
      const h=height((i/hz)%5.5);
      lift.setNextKinematicTranslation({x:0,y:h,z:0});
      world.step();
      const gy=gate.translation().y;
      minGate=Math.min(minGate,gy);
      if(h>.045)maxClosed=Math.max(maxClosed,gy);
      world.contactPair(follower,pad,m=>{
        if(m.numContacts()>0){padFirst??={tick:i,h,gy};lastPad={tick:i,h,gy};}
      });
      if(!b)continue;
      world.contactPair(c,barrier,m=>{if(m.numContacts()>0)barrierFirst??=stamp(i,hz,h,b,gate);});
      const z=b.translation().z;
      if(previous<.025&&z>=.025&&b.linvel().z>0)
        crossings.push({...stamp(i,hz,h,b,gate),lastPad});
      previous=z;
    }
    return {hz,arrival,mode,barrierFirst,padFirst,minGate,maxClosed,crossings,end:b.translation()};
  } finally {world.free();}
}
const rows=[];
for(const hz of [960,1920])for(const arrival of [.05,.30,.55,4.60])
  for(const mode of ['solid','pad-sensor','barrier-sensor'])rows.push(simulate(hz,arrival,mode));
console.log(JSON.stringify(rows,null,2));
