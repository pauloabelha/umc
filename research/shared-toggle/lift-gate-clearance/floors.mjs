import R from '@dimforge/rapier3d-compat';
await R.init();
const rows=[];
const cases=['intact','no-walls','floor-cut','floor-and-wall-cut'];
for(const hz of [960,1920])for(const name of cases){
  const gy=-9.81,start=-.041,anchor=0,target=0;
  const w=new R.World({x:0,y:gy,z:0});w.timestep=1/hz;
  const fixed=w.createRigidBody(R.RigidBodyDesc.fixed());
  const slider=w.createRigidBody(R.RigidBodyDesc.dynamic().setCanSleep(false).setTranslation(0,start,0));
  const barrier=w.createCollider(R.ColliderDesc.cuboid(.019,.015,.002).setTranslation(0,.014,-.012).setDensity(65),slider);
  const follower=w.createCollider(R.ColliderDesc.cuboid(.013,.003,.003).setTranslation(.034,.026,-.012).setDensity(65),slider);
  const env=[];
  for(const [z,half] of [[-.052,.037],[.030,.039]])env.push(w.createCollider(
    R.ColliderDesc.cuboid(.023,.003,half).setTranslation(0,-.003-.11*(z+.012),z)
      .setRotation({x:Math.sin(.055),y:0,z:0,w:Math.cos(.055)}).setSensor(name.includes("floor-"))));
  if(!['no-walls','floor-and-wall-cut'].includes(name))for(const x of [-.022,.022])env.push(w.createCollider(
    R.ColliderDesc.cuboid(.002,.022,.081).setTranslation(x,.009,-.01)
      .setSensor(name===(x>0?'positive-wall-cut':'negative-wall-cut'))));
  const observed=new Set();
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
  for(let i=1;i<=hz;i++){w.step();for(const [j,c] of [barrier,follower].entries())for(const [k,e] of env.entries())w.contactPair(c,e,m=>{if(m.numContacts())observed.add(j+':'+k);});if(i===hz/4||i===hz)snap(i);}
  rows.push({hz,gy,name,start,anchor,target,samples,contacts:[...observed].sort()});
  w.free();
}
console.log(JSON.stringify(rows,null,2));
