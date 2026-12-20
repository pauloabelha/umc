import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {default:R}=await import(require.resolve('@dimforge/rapier3d-compat',{paths:[process.env.UMC_REPO??process.cwd()]}));
await R.init();
function trial(hz,sign,speed,offset,enabled) {
  const world=new R.World({x:0,y:-9.81,z:0}); world.timestep=1/hz; world.lengthUnit=.1;
  const box=(x,y,z,a,b,c,sensor=false)=>world.createCollider(R.ColliderDesc.cuboid(a,b,c).setTranslation(x,y,z).setSensor(sensor).setFriction(.35).setRestitution(0));
  const jaws=[-1,1].map(s=>box(s*.016,.049,0,.003,.030,.018,!enabled));
  box(0,-.016,0,.019,.003,.018);
  for(const s of [-1,1]) box(s*.017,-.008,0,.003,.008,.018);
  const body=world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(offset,.070,0).setLinvel(sign*speed,-.10,0).setCcdEnabled(true));
  const ball=world.createCollider(R.ColliderDesc.ball(.009).setDensity(1000).setFriction(.35).setRestitution(.05),body);
  let exit=null, contacts=0, retained=0, final=null;
  for(let i=0;i<hz;i++) {
    world.step(); const p=body.translation(),v=body.linvel();
    if(p.y<.008&&!exit) exit={x:p.x,vx:v.x,t:(i+1)/hz};
    if(i>=hz*3/4&&Math.abs(p.x)<.0055&&Math.abs(p.z)<.008&&p.y>-.006&&p.y<.002)retained++;
    for(const jaw of jaws)world.contactPair(ball,jaw,m=>{if(m.numSolverContacts())contacts++});
    final={x:p.x,y:p.y};
  }
  world.free();
  return {hz,sign,speed,offset,enabled,exit,contacts,retained,final,pass:!!exit&&Math.abs(exit.vx)<=.10&&retained===hz/4&&(!enabled||contacts>0)};
}
const rows=[];
for(const hz of [960,1920,3840])for(const enabled of [true,false])for(const sign of [-1,1])
  for(const speed of [.35,.55,.75])for(const offset of [-.002,0,.002])rows.push(trial(hz,sign,speed,offset,enabled));
console.log(JSON.stringify(rows,null,2));
