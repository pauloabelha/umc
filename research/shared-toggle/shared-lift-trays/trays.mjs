import fs from 'node:fs';
import R from '@dimforge/rapier3d-compat';
await R.init();
const src=process.argv[2];
const {mouth}=JSON.parse(fs.readFileSync(
  src+'/research/shared-toggle/blind-return-dock/receipts.json','utf8')).entries.find(e=>e.installed);
const reader=.06596170831152055, rise=.205, cell=.06, radius=.011;
const ease=v=>{const x=Math.max(0,Math.min(v,1));return x*x*(3-2*x);};
function trial(hz,lane,delay,power){
  const world=new R.World({x:0,y:-9.81,z:0});
  try {
    world.timestep=1/hz;
    const carrier=world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased());
    const add=(hx,hy,hz,x,y,z)=>world.createCollider(
      R.ColliderDesc.cuboid(hx,hy,hz).setTranslation(x,y,z).setFriction(.65).setRestitution(0),carrier);
    for(const j of [-1,0,1]){
      const x=j*cell;
      add(.023,.003,.070,x,-.016,.034);
      add(.023,.027,.002,x,.011,.104);
      for(const s of [-1,1])add(.002,.029,.070,x+s*.021,.010,.034);
    }
    const x=lane*cell;
    let ball=null, crest=null, release=null, escape=null;
    for(let i=1;i<=Math.ceil(4.375*hz);i++){
      if(i===1+Math.round(delay*hz)){
        ball=world.createRigidBody(R.RigidBodyDesc.dynamic().setCcdEnabled(true).setTranslation(x,0,0));
        world.createCollider(R.ColliderDesc.ball(radius).setMass(.005).setFriction(.65).setRestitution(0),ball);
        const [vx,vy,vz]=mouth.velocity;
        ball.setLinvel({x:vx,y:vy,z:vz},true);
      }
      const t=i/hz, h=power?rise*ease((t-.4)/2):0;
      const a=power?-.610865*ease((t-2.4)/.4):0;
      carrier.setNextKinematicTranslation({x:0,y:h,z:0});
      carrier.setNextKinematicRotation({x:Math.sin(a/2),y:0,z:0,w:Math.cos(a/2)});
      world.step();
      if(!ball)continue;
      const p=ball.translation(),v=ball.linvel();
      const sample=()=>({tick:i,dx:p.x-x,worldY:p.y+mouth.position[1],z:p.z,vz:v.z});
      if(t<2.4 && !escape && (p.z<-.035||p.z>.116||Math.abs(p.x-x)>.025))escape=sample();
      if(i===Math.round(2.4*hz))crest=sample();
      if(t>2.4&&!release&&p.z<-.035&&v.z<0)release=sample();
    }
    const passes=!escape && (power
      ? !!release && release.worldY>reader && crest.worldY>reader && Math.abs(release.dx)<.025
      : !release);
    return {hz,lane,delay,power,crest,escape,release,passes};
  } finally {world.free();}
}
const cases=[];
for(const hz of [960,1920])for(const lane of [-1,0,1])for(const delay of [0,.10,.20])
  for(const power of [true,false])cases.push(trial(hz,lane,delay,power));
console.log(JSON.stringify({reader,cell,rise,cases},null,2));
