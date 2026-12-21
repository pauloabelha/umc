import R from '@dimforge/rapier3d-compat';
await R.init();

const cuboid = ([a,b,c],[x,y,z]) =>
  R.ColliderDesc.cuboid(a,b,c).setTranslation(x,y,z);

// The crossbar passes beneath the floor and wall. An inner stem moves
// through the full floor slot; an outer stem stays outside the rail.
const moving = [
  [[.019,.015,.002], [0,.014,-.012]],
  [[.003,.025,.002], [0,-.025,-.012]],
  [[.029,.002,.002], [.027,-.049,-.012]],
  [[.003,.038,.003], [.055,-.012,-.012]],
  [[.007,.003,.003], [.055,.026,-.012]],
];

function buildRails(world, wide) {
  const floor = wide ? [[-.052,.034],[.030,.036]] : [[-.052,.037],[.030,.039]];
  const rails = floor.map(([z,half]) => world.createCollider(
    cuboid([.023,.003,half],[0,-.003-.11*(z+.012),z])
      .setRotation({x:Math.sin(.055),y:0,z:0,w:Math.cos(.055)})));
  for (const x of [-.022,.022])
    rails.push(world.createCollider(cuboid([.002,.022,.081],[x,.009,-.01])));
  return rails;
}

function run(hz, layout, target) {
  const world = new R.World({x:0,y:-9.81,z:0});
  world.timestep=1/hz;
  try {
    const frame = world.createRigidBody(R.RigidBodyDesc.fixed());
    const slider = world.createRigidBody(
      R.RigidBodyDesc.dynamic().setCanSleep(false).setTranslation(0,-.041,0));
    const parts = moving.map(([half,pos]) =>
      world.createCollider(cuboid(half,pos).setDensity(65),slider));
    const rails = layout === 'bare' ? [] : buildRails(world,layout === 'wide');
    const sweepContacts = new Set();
    for(let mm=-58;mm<=1;mm++) {
      for(const [p,c] of parts.entries()) for(const [r,rail] of rails.entries()) {
        const center=c.translation();
        const sweep=c.shape.contactShape(
          {x:center.x,y:center.y+.041+mm/1000,z:center.z},c.rotation(),
          rail.shape,rail.translation(),rail.rotation(),.001);
        if(sweep?.distance<=0) sweepContacts.add(p+':'+r);
      }
    }
    const spring = world.createImpulseJoint(R.JointData.prismatic(
      {x:0,y:0,z:0},{x:0,y:0,z:0},{x:0,y:1,z:0}),frame,slider,true);
    spring.setLimits(-.058,.001);
    spring.configureMotorModel(R.MotorModel.AccelerationBased);
    spring.configureMotorPosition(target,2400,45);
    const contacts=new Set();
    for(let i=0;i<hz;i++) {
      world.step();
      for(const [p,c] of parts.entries()) for(const [r,rail] of rails.entries())
        world.contactPair(c,rail,m=>{if(m.numContacts())contacts.add(p+':'+r);});
    }
    const y=slider.translation().y;
    return {hz,layout,target,y, top:y+.029, rotation:slider.rotation(),
      contacts:[...contacts],sweepContacts:[...sweepContacts]};
  } finally { world.free(); }
}

const rows=[960,1920].flatMap(hz=>[0,.013].flatMap(target=>
  ['bare','wide','narrow'].map(layout=>run(hz,layout,target))));
console.log(JSON.stringify(rows,null,2));
