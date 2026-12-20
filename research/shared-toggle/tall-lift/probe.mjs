import R from '@dimforge/rapier3d-compat';
await R.init();
const root=process.argv[2];
const f=await import('node:fs');
const snapshot=JSON.parse(f.readFileSync(root+'/research/shared-toggle/blind-return-dock/receipts.json','utf8')).entries.find(e=>e.installed).mouth;
const start=snapshot.position, reader=.06596170831152055;
const T=1/960, rise=.205, radius=.011, back=-.035, halfW=.019;
if(2*halfW<=2*radius || start[1]+rise<=reader) throw Error('preflight');
function test(power){
 let world=new R.World({x:0,y:-9.81,z:0}); world.timestep=T;
 let tray=world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased());
 function box(hx,hy,hz,x,y,z){
  world.createCollider(R.ColliderDesc.cuboid(hx,hy,hz).setTranslation(x,y,z).setFriction(.65).setRestitution(0),tray);
 }
 box(.023,.003,.070,0,-.016,.034); // near end -36 mm, far +104 mm
 box(.023,.027,.002,0,.011,.104); // stock-style terminal bumper
 for(const s of [-1,1])box(.002,.029,.070,s*.021,.010,.034);
 const ball=world.createRigidBody(R.RigidBodyDesc.dynamic().setCcdEnabled(true));
 world.createCollider(R.ColliderDesc.ball(radius).setMass(.005).setFriction(.65).setRestitution(0),ball);
 ball.setLinvel({x:snapshot.velocity[0],y:snapshot.velocity[1],z:snapshot.velocity[2]},true);
 const ease=(v)=>{const x=Math.max(0,Math.min(v,1));return x*x*(3-2*x)};
 let settled=null, crest=null, earlierEscape=false, release=null;
 for(let i=1;i<=4200;i++){
  const t=i*T,h=power?rise*ease((t-.4)/2):0;
  const a=power?-.610865*ease((t-2.4)/.4):0;
  tray.setNextKinematicTranslation({x:0,y:h,z:0});
  tray.setNextKinematicRotation({x:Math.sin(a/2),y:0,z:0,w:Math.cos(a/2)});
  world.step();
  const p=ball.translation(),v=ball.linvel();
  if(t<2.4&&(p.z<back||p.z>.116||Math.abs(p.x)>.025))earlierEscape=true;
  if(i===384)settled={y:p.y,z:p.z,speed:Math.hypot(v.x,v.y,v.z)};
  if(i===2304)crest={y:p.y+start[1],z:p.z};
  if(t>2.4&&!release&&p.z<back&&v.z<0) release={t,x:p.x+start[0],y:p.y+start[1],z:p.z+start[2],velocity:[v.x,v.y,v.z]};
 }
 const passes=(!earlierEscape&&!!release&&release.y>reader&&crest.y>reader);
 world.free();
 return {settled,crest,earlierEscape,release,passes};
}
const actual=test(true),negative=test(false);
console.log(JSON.stringify({reader,nominalRise:rise,blindMouth:start,actual,negative},null,2));
