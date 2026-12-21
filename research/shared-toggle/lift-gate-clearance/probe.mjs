import R from '@dimforge/rapier3d-compat';
await R.init();
const rows=[];
const cases=[
  ['original',-.041,0,0],
  ['target-offset',-.041,0,.041],
  ['aligned-zero',-.041,-.041,0],
  ['aligned-target-offset',-.041,-.041,.041],
  ['center-origin',0,0,0],
  ['motor-off',-.041,0,null],
];
for(const hz of [960,1920])for(const gy of [0,-9.81])for(const [name,start,anchor,target] of cases){
  const w=new R.World({x:0,y:gy,z:0});w.timestep=1/hz;
  const fixed=w.createRigidBody(R.RigidBodyDesc.fixed());
  const slider=w.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false).setTranslation(0,start,0));
  w.createCollider(R.ColliderDesc.cuboid(.019,.015,.002).setTranslation(0,.014,-.012).setDensity(65).setCollisionGroups(0),slider);
  w.createCollider(R.ColliderDesc.cuboid(.013,.003,.003).setTranslation(.034,.026,-.012).setDensity(65).setCollisionGroups(0),slider);
  const joint=w.createImpulseJoint(R.JointData.prismatic({x:0,y:anchor,z:0},{x:0,y:0,z:0},{x:0,y:1,z:0}),fixed,slider,true);
  joint.setLimits(-.058,.001);
  joint.configureMotorModel(R.MotorModel.AccelerationBased);
  if(target!==null)joint.configureMotorPosition(target,2400,45);
  const samples=[];
  const snap=i=>{
    const y=slider.translation().y,a=fixed.translation().y+joint.anchor1().y,b=y+joint.anchor2().y;
    samples.push({i,y,a,b,q:b-a,v:slider.linvel().y});
  };
  snap(0);
  for(let i=1;i<=hz;i++){w.step();if(i===hz/4||i===hz)snap(i);}
  rows.push({hz,gy,name,start,anchor,target,samples});
  w.free();
}
console.log(JSON.stringify(rows,null,2));
