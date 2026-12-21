import R from '@dimforge/rapier3d-compat';
await R.init();
const hingeY=.032, hingeZ=-.012, pinR=.0015, reach=.007;
const target=80*Math.PI/180;
const lower=hingeY-reach*Math.sin(target)+pinR;
const half={x:.003,y:.013,z:.005};
const travel=.020;
const padZ=hingeZ+.005;
const yOffset=t=>travel*(t<1?1-t:t<=1.5?0:Math.min(1,t-1.5));
const cuboid=(a,b,c,x,y,z)=>R.ColliderDesc.cuboid(a,b,c).setTranslation(x,y,z);
const names=['outer','center','paired'];
const positions={outer:[.055],center:[0],paired:[-.055,.055]};

function distance(center,point) {
  const q=['x','y','z'].map(k=>Math.abs(point[k]-center[k])-half[k]);
  return Math.hypot(...q.map(a=>Math.max(0,a)))+Math.min(0,Math.max(...q))-pinR;
}

function run(hz,layout,cut,frequency) {
  const world=new R.World({x:0,y:-9.81,z:0});
  world.timestep=1/hz;
  world.integrationParameters.lengthUnit=.06;
  if(frequency!==null)world.integrationParameters.contact_natural_frequency=frequency;
  try {
    const frame=world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(0,hingeY,hingeZ));
    const gate=world.createRigidBody(
      R.RigidBodyDesc.dynamic().setCanSleep(false).setTranslation(0,hingeY,hingeZ));
    world.createCollider(cuboid(.018,.014,.0013,0,-.014,0).setDensity(65),gate);
    // Hold mass and transverse inertia approximately constant across layouts.
    world.createCollider(cuboid(.057,.001,.001,0,0,0).setDensity(30),gate);
    const carriage=world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased()
      .setTranslation(0,travel,0));
    const pairs=positions[layout].map(x=>({
      x,
      pin:world.createCollider(R.ColliderDesc.ball(pinR).setTranslation(x,0,reach)
        .setDensity(65/positions[layout].length).setFriction(.15),gate),
      pad:world.createCollider(cuboid(half.x,half.y,half.z,x,lower+half.y,padZ)
        .setFriction(.15).setSensor(cut),carriage),
    }));
    const spring=world.createImpulseJoint(R.JointData.revolute(
      {x:0,y:0,z:0},{x:0,y:0,z:0},{x:1,y:0,z:0}),frame,gate,true);
    spring.setLimits(0,1.45);
    spring.configureMotorModel(R.MotorModel.AccelerationBased);
    spring.configureMotorPosition(0,1100,35);
    let angle=0,maxAngle=0,holdAngle=Infinity,holdGap=Infinity,
      maxImpulse=0,peakHeldVertical=.0,peakHeldTilt=.0;
    const samples=[];
    for(let i=1;i<=3*hz;i++) {
      const t=i/hz;
      carriage.setNextKinematicTranslation({x:0,y:yOffset(t),z:0});
      world.step();
      const v=gate.rotation();
      angle=2*Math.atan2(v.x,v.w);
      maxAngle=Math.max(maxAngle,angle);
      let vertical=0,tilt=0;
      const contact=pairs.map(({x,pad,pin})=>{
        let impulse=0,forceY=0,normalY=null;
        world.contactPair(pad,pin,m=>{
          normalY=m.normal().y;
          for(let j=0;j<m.numContacts();j++) {
            const r=m.contactImpulse(j);
            impulse+=r;
            forceY+=r*Math.abs(normalY);
          }
        });
        vertical+=forceY;
        tilt+=x*forceY;
        maxImpulse=Math.max(maxImpulse,impulse);
        return {gap:distance(pad.translation(),pin.translation()),impulse,normalY};
      });
      if(t>=1.25&&t<=1.5) {
        holdAngle=Math.min(holdAngle,angle);
        holdGap=Math.min(holdGap,...contact.map(c=>c.gap));
        peakHeldVertical=Math.max(peakHeldVertical,vertical);
        peakHeldTilt=Math.max(peakHeldTilt,Math.abs(tilt));
      }
      if(i%(hz/20)===0)samples.push({t,angle,contact,vertical,tilt});
    }
    const passed=cut?maxAngle<=5*Math.PI/180&&maxImpulse===0:
      holdAngle>=75*Math.PI/180&&holdGap>=-.00025&&peakHeldVertical>1e-7&&angle<=5*Math.PI/180;
    return {hz,layout,cut,frequency,passed,maxAngle,holdAngle,holdGap,angle,maxImpulse,peakHeldVertical,peakHeldTilt,samples};
  } finally {world.free();}
}
console.log(JSON.stringify([960,1920].flatMap(hz=>names.flatMap(layout=>
  [null,120,480,960].flatMap(frequency=>[false,true].map(cut=>run(hz,layout,cut,frequency))))),null,2));
