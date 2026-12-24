/** Uncalibrated stock-shaped M-18 proxy. No solver callback changes motion.
 * Coordinates are cell-native; SI conversion is a provisional fixture scale.
 * Model is a sensitivity tool, not a stock qualification. */
import R from '@dimforge/rapier3d-compat';
await R.init();
const pitch=.04, radius=.25, unitMass=.002;
const v=(x,y,z)=>({x:x*pitch,y:y*pitch,z:z*pitch});
const rot=a=>({x:0,y:0,z:Math.sin(a/2),w:Math.cos(a/2)});
export const geometry={length:2.5, pivot:[0,0,0], inlet:[-1.15,.55,0], receiver:[1.1,-1.3,0], maxTilt:1.35, radius, pitch, unitMass,
  floor:[[-1.25,.32,.35],[-.72,.17,.43],[-.15,.02,.51],[.45,-.10,.58],[.86,-.11,.58],[1.13,.03,.52],[1.25,.29,.38]]};
// floor profiles: [x, elevation, inside half width]. Side and curved front
// are collision solids, attached to one freely rotating rigid body.
function tray(world, restoringMass, offset){
  const fixed=world.createRigidBody(R.RigidBodyDesc.fixed());
  const body=world.createRigidBody(R.RigidBodyDesc.dynamic().setAngularDamping(.35));
  const box=(x,y,z,hx,hy,hz,a=0,mass=.00004)=>world.createCollider(R.ColliderDesc.cuboid(hx*pitch,hy*pitch,hz*pitch)
    .setTranslation(...[x,y,z].map(n=>n*pitch)).setRotation(rot(a)).setMass(mass).setFriction(.28).setRestitution(.03),body);
  const pts=geometry.floor;
  for(let i=0;i<pts.length-1;i++){
    const [x,y,w]=pts[i], [X,Y,W]=pts[i+1], dx=X-x,dy=Y-y, a=Math.atan2(dy,dx),L=Math.hypot(dx,dy);
    box((x+X)/2,(y+Y)/2-.035,0,L/2+.008,.035,(w+W)/2,a);
    for(const sign of [-1,1])box((x+X)/2,(y+Y)/2+.19,sign*(w+W)/2,L/2+.016,.20,.035,a);
  }
  // Upturned finite lip, not a gated output. Balls may roll over it.
  box(1.265,.42,0,.035,.13,.38);
  // Effective empty mass balance; NOT evidence for a hidden stock weight.
  // A small fixed mass on the tray changes only its inertial properties.
  const mass=R.ColliderDesc.ball(.04*pitch).setTranslation(-offset*pitch,.20*pitch,0).setSensor(true).setMass(restoringMass*unitMass);
  world.createCollider(mass,body);
  const joint=world.createImpulseJoint(R.JointData.revolute(v(0,0,0),v(0,0,0),{x:0,y:0,z:1}),fixed,body,true);
  joint.setLimits(-geometry.maxTilt,0);
  return body;
}
function run({order, restoringMass, offset, releaseGap, lateral=0}){
  const world=new R.World({x:0,y:-9.81,z:0}); world.timestep=1/960;
  const body=tray(world,restoringMass,offset); const balls=[]; const events=[];
  // A wide receiver is an observation fixture, not a claimed stock connection.
  const floor=world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(.5*pitch,-2*pitch,0));
  world.createCollider(R.ColliderDesc.cuboid(3*pitch,.06*pitch,1.5*pitch).setFriction(.5),floor);
  let next=0, minAngle=0; const samples=[]; const total=1+releaseGap*(order.length-1)+3;
  const pos=b=>{let p=b.translation();return [p.x/pitch,p.y/pitch,p.z/pitch]};
  const angle=()=>{const q=body.rotation();return 2*Math.atan2(q.z,q.w)};
  for(let tick=0;tick<=Math.round(total*960);tick++){
    const t=tick/960;
    if(next<order.length && t>=.5+next*releaseGap){
      const type=order[next];const b=world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(-1.0*pitch,.95*pitch,lateral*pitch).setCcdEnabled(true));
      world.createCollider(R.ColliderDesc.ball(radius*pitch).setMass(unitMass*(type==='metal'?2.0:1)).setFriction(.27).setRestitution(.03),b);
      balls.push({type,b,released:false}); events.push({type:'feed',marble:next,t});next++;
    }
    world.step(); minAngle=Math.min(minAngle,angle());
    for(const [i,item] of balls.entries())if(!item.released){const p=pos(item.b);if(p[1]<-1.55){item.released=true;events.push({type:'below-tray',marble:i,t,position:p});}}
    if(tick%240===0)samples.push({t,angle:angle(),balls:balls.map(x=>pos(x.b))});
  }
  const releases=events.filter(x=>x.type==='below-tray');
  const premature=releases.some(x=>x.t<.5+(order.length-1)*releaseGap);
  const result={order,restoringMass,offset,releaseGap,lateral,minimumAngle:minAngle,finalAngle:angle(),released:releases.length,premature,reset:Math.abs(angle())<.05,events,samples,finalPositions:balls.map(x=>pos(x.b))};
  world.free();return result;
}
if(process.argv[1]?.endsWith('m18.mjs')){
 const rows=[]; for(const restoringMass of [1,2,3,4,5,6])for(const order of [['ordinary'],['metal'],['ordinary','metal'],['metal','ordinary']])for(const releaseGap of [.75,1.5])rows.push(run({order,restoringMass,offset:.7,releaseGap}));
 console.log(JSON.stringify({status:'uncalibrated',engine:'Rapier 3D 0.20.0',geometry,rows},null,2));
}
