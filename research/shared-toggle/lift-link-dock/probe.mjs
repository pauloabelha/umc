import R from '@dimforge/rapier3d-compat';
import {rad,hinge,crank,input,geometry} from '../lift-captive-link/geometry.mjs';
await R.init();
const {totalTravel,holdMargin,minimumTransmission,minimumVerticalLink,crossingSideGap} = geometry;
if (!(totalTravel<=.010 && holdMargin>.00025 && minimumTransmission>=.005 &&
    minimumVerticalLink>.017 && crossingSideGap>=.001)) throw Error(JSON.stringify(geometry));
const xAxis = {x:1,y:0,z:0};
const zero = {x:0,y:0,z:0};
const minus=(a,b)=>({x:a.x-b.x,y:a.y-b.y,z:a.z-b.z});
const midpoint=(a,b)=>({x:(a.x+b.x)/2,y:(a.y+b.y)/2,z:(a.z+b.z)/2});
const location=(desc,p)=>desc.setTranslation(p.x,p.y,p.z);
const clamp=v=>Math.max(0,Math.min(1,v));
const ease=v=>clamp(v)**2*(3-2*clamp(v));
const period=5.5;
const height=t=>.205*(ease((t-.4)/2)-ease((t-3.6)/1.5));
const inHold=t=>t>=.25&&t<=.4 ? 0 : t>=5.2&&t<=5.4 ? 1 : -1;
const followerHalf=.002, padHalf=.002, mountOffset=.004;
const depression=totalTravel+.0001;
const motionLimit=.0092;
const eps=.00025;
const loadSweep = process.argv.includes('--load-sweep');
const balanceSweep = process.argv.includes('--balance-sweep');
const resetSweep = process.argv.includes('--reset-sweep');
const seatSweep = process.argv.includes('--seat-sweep');
const startSweep = process.argv.includes('--start-sweep');
const setbackSweep = process.argv.includes('--setback-sweep');
const usePreload = setbackSweep || startSweep || seatSweep || resetSweep || balanceSweep || loadSweep || process.argv.includes('--preload');
const loadLevels = [0,25,50,75,80];
const loadStage = 1.4;
const loadHeights = loadLevels.map((a,i)=>i===loadLevels.length-1?0:
  depression-(input(0).y-input(rad(a)).y));
function loadHeight(t) {
  const index=Math.min(loadHeights.length-1,Math.floor(t/loadStage));
  const prev=index===0?.015:loadHeights[index-1];
  return prev+(loadHeights[index]-prev)*ease((t-index*loadStage)/.6);
}
const returnSpring = {preload:.01281,stiffness:.25,damping:.015};
function impulse(w,a,b,vertical=false) {
  let total=0;
  w.contactPair(a,b,m=>{
    if(vertical && Math.abs(m.normal().y)<.9) return;
    for(let j=0;j<m.numContacts();j++) total+=Math.max(0,m.contactImpulse(j));
  });
  return total;
}
function worldAnchor(body,p) {
  // This is a diagnostic. Do not assume that angles stay exactly in the plane.
  const q=body.rotation(), o=body.translation();
  const x=2*(q.y*p.z-q.z*p.y), y=2*(q.z*p.x-q.x*p.z), z=2*(q.x*p.y-q.y*p.x);
  return {x:o.x+p.x+q.w*x+q.y*z-q.z*y,
    y:o.y+p.y+q.w*y+q.z*x-q.x*z,z:o.z+p.z+q.w*z+q.x*y-q.y*x};
}
// Cuboid mass and inertia about the hinge, using metres and kilograms.
const bladeMass=.038*.030*.004*65;
const shaftMass=.116*.002*.002*30;
const originalInertia=bladeMass*((.030**2+.004**2)/12+.015**2)
  +shaftMass*(.002**2+.002**2)/12;
const armMass=.003*.015*.002*65;
const balanceMass=(bladeMass*.015/2-armMass*.0075)/.015;
if(!(balanceMass>0&&.035-.003>.023&&.035+.003<.055-.005))
  throw Error('Counterweight lateral clearance or mass is invalid');
const seatLoad=.005*9.81*Math.tan(.11);
function run(hz,mode,cutGateSpring=false,quasi=false,balanced=false,seatCase=null) {
  const w=new R.World({x:0,y:-9.81,z:0});
  w.timestep=1/hz;
  w.integrationParameters.lengthUnit=.06;
  try {
    const frame=w.createRigidBody(location(R.RigidBodyDesc.fixed(),hinge));
    const q0=seatCase?.clearStart ? .04 : 0;
    const gate=w.createRigidBody(location(R.RigidBodyDesc.dynamic().setCanSleep(false),hinge)
      .setRotation({x:Math.sin(q0/2),y:0,z:0,w:Math.cos(q0/2)}));
    const faceGap=.00155+(seatCase?.setback??0);
    const clearance={
      weight:.012*Math.sin(q0)-.002*Math.cos(q0)+faceGap,
      arm:-.001*Math.cos(q0)+faceGap,
      shaft:.011-.001,
    };
    if(seatCase?.clearStart && Object.values(clearance).some(x=>x<=0))
      throw Error('Clear start overlaps a seat');
    const blade=w.createCollider(R.ColliderDesc.cuboid(.019,.015,.002).setTranslation(0,-.015,0).setDensity(65),gate);
    const shaft=w.createCollider(R.ColliderDesc.cuboid(.058,.001,.001).setDensity(30),gate);
    const weights=balanced ? [-.035,.035].flatMap(x=>[
      w.createCollider(R.ColliderDesc.cuboid(.0015,.0075,.001)
        .setTranslation(x,.0075,0).setDensity(65),gate),
      w.createCollider(R.ColliderDesc.cuboid(.003,.003,.002)
        .setTranslation(x,.015,0).setMass(balanceMass),gate),
    ]) : [];
    const seats=seatCase ? [-.035,.035].map(x=>w.createCollider(
      R.ColliderDesc.cuboid(.004,.004,.002)
        .setTranslation(x,hinge.y+.015,hinge.z-(.00355+(seatCase.setback??0)))
        .setFriction(0).setSensor(seatCase.cut))) : [];
    const joint=w.createImpulseJoint(R.JointData.revolute(zero,zero,xAxis),frame,gate,true);
    joint.setLimits(0,1.45);
    joint.configureMotorModel(R.MotorModel.AccelerationBased);
    if(!balanceSweep&&!cutGateSpring) joint.configureMotorPosition(0,1100,35);
    const c=crank(q0), s=input(0), start=input(q0), center=midpoint(c,start);
    const carriage=w.createRigidBody(location(R.RigidBodyDesc.dynamic().setCanSleep(false),start));
    const guide=w.createImpulseJoint(R.JointData.prismatic(
      minus(s,hinge),zero,{x:0,y:1,z:0}),frame,carriage,true);
    guide.setLimits(-motionLimit,0);
    if(!usePreload) {
      guide.configureMotorModel(R.MotorModel.AccelerationBased);
      guide.configureMotorPosition(.001,1100,35);
    }
    const follower=w.createCollider(R.ColliderDesc.cuboid(.004,followerHalf,.004)
      .setTranslation(0,mountOffset,0).setMass(.001),carriage);
    const padBase=s.y+mountOffset+followerHalf+padHalf-depression;
    const tray=w.createRigidBody(R.RigidBodyDesc.kinematicPositionBased()
      .setTranslation(s.x,padBase+(quasi||seatCase?.static ? .015 : .205),s.z));
    const pad=w.createCollider(R.ColliderDesc.cuboid(.005,padHalf,.005)
      .setSensor(mode==='pad-cut'),tray);
    let rodCollider=null;
    const links=[];
    if(mode!=='rod-cut') {
      const rod=w.createRigidBody(location(R.RigidBodyDesc.dynamic().setCanSleep(false),center));
      const turn=Math.atan2(start.z-c.z,start.y-c.y);
      rodCollider=w.createCollider(R.ColliderDesc.cuboid(.002,.009,.002)
        .setRotation({x:Math.sin(turn/2),y:0,z:0,w:Math.cos(turn/2)})
        .setDensity(65),rod);
      for(const [body,anchor,a] of [[gate,c,minus(crank(0),hinge)],[carriage,start,zero]]) {
        const b=minus(anchor,center);
        const bearing=w.createImpulseJoint(R.JointData.revolute(a,b,xAxis),body,rod,true);
        bearing.setContactsEnabled(false);
        links.push([body,a,rod,b]);
      }
    }
    const reads=Array.from({length:4},()=>({minAngle:Infinity,minStroke:Infinity,maxImpulse:0}));
    let maxAngle=0, maxPinError=0, maxStroke=0, maxOverlap=0, outsideAngle=0, outsideStroke=0;
    let minAwayGap=Infinity, wrongImpulse=0, peakImpulse=0;
    const sampled=[];
    const loads=loadLevels.map(level=>({level,n:0,angleSum:0,forceSum:0,
      springSum:0,gapSum:0,minAngle:Infinity,maxAngle:-Infinity,minGap:Infinity,pinError:0}));
    const startTrace={peakSeatImpulse:0,maxAngle:0,away:null};
    let lastSeatTime=null;
    const support={n:0,forceSum:0,minNormalZ:1,minAngle:Infinity,maxAngle:-Infinity,
      maxStroke:0,maxBearing:0,wrongImpulse:0};
    for(let i=1;i<=(seatCase?.static?3:quasi?loadLevels.length*loadStage:3*period)*hz;i++) {
      const t=i/hz, phase=t%period;
      const h=seatCase?.static ? .015 : quasi ? loadHeight(t) : t<=period ? height(phase)+.205*(1-ease(t/.20)) : height(phase);
      tray.setNextKinematicTranslation({x:s.x,y:padBase+h,z:s.z});
      let returnForce = 0;
      if(usePreload&&mode!=='follower-cut') {
        const compression = s.y - carriage.translation().y;
        returnForce = returnSpring.preload + returnSpring.stiffness * compression
          - returnSpring.damping * carriage.linvel().y;
        carriage.resetForces(false);
        carriage.addForce({x:0,y:returnForce,z:0},true);
      }
      if(balanceSweep&&!cutGateSpring) {
        const q=gate.rotation();
        const theta=2*Math.atan2(q.x,q.w);
        gate.resetTorques(false);
        gate.addTorque({x:-originalInertia*(1100*theta+35*gate.angvel().x),y:0,z:0},true);
      }
      if(seatCase?.static&&seatCase.loaded) {
        gate.resetForces(false);
        gate.resetTorques(false);
        gate.addForceAtPoint({x:0,y:0,z:seatLoad*ease(t/.5)},
          worldAnchor(gate,{x:0,y:-.0197,z:-.002}),true);
      }
      w.step();
      let seatImpulse=0;
      if(startSweep||setbackSweep) {
        seatImpulse=seats.reduce((sum,part,j)=>sum+impulse(w,part,weights[2*j+1]),0);
        if(seatImpulse>1e-9) lastSeatTime=t;
        if(t<=.2) {
          startTrace.peakSeatImpulse=Math.max(startTrace.peakSeatImpulse,seatImpulse);
          const q=gate.rotation();
          startTrace.maxAngle=Math.max(startTrace.maxAngle,Math.abs(2*Math.atan2(q.x,q.w)));
        }
      }
      // First whole cycle positions and settles the passive assembly.
      if(!quasi&&!seatCase?.static&&t<=period) continue;
      const q=gate.rotation();
      const angle=2*Math.atan2(q.x,q.w);
      const stroke=s.y-carriage.translation().y;
      const push=impulse(w,pad,follower,true);
      const gap=pad.translation().y-padHalf-follower.translation().y-followerHalf;
      peakImpulse=Math.max(peakImpulse,push);
      maxAngle=Math.max(maxAngle,Math.abs(angle));
      maxStroke=Math.max(maxStroke,stroke);
      if(mode!=='pad-cut') maxOverlap=Math.max(maxOverlap,-gap);
      if(h>=.010) {
        outsideAngle=Math.max(outsideAngle,Math.abs(angle));
        if((startSweep||setbackSweep)&&(!startTrace.away||Math.abs(stroke)>outsideStroke))
          startTrace.away={t,phase,angle,stroke,seatImpulse,lastSeatTime};
        outsideStroke=Math.max(outsideStroke,Math.abs(stroke));
      }
      if(h>=.015) minAwayGap=Math.min(minAwayGap,gap);
      wrongImpulse=Math.max(wrongImpulse,...[blade,shaft,rodCollider,...weights].filter(Boolean)
        .flatMap(part=>[impulse(w,pad,part), part===rodCollider?impulse(w,follower,part):0]));
      const errors=links.map(([a,p,b,k])=>{
        const d=minus(worldAnchor(a,p),worldAnchor(b,k));
        return Math.hypot(d.x,d.y,d.z);
      });
      maxPinError=Math.max(maxPinError,...errors);
      if(seatCase?.static) {
        if(t>2.5) {
          support.n++;
          support.minAngle=Math.min(support.minAngle,angle);
          support.maxAngle=Math.max(support.maxAngle,angle);
          support.maxStroke=Math.max(support.maxStroke,Math.abs(stroke));
          support.maxBearing=Math.max(support.maxBearing,...errors);
          seats.forEach((seat,j)=>{
            w.contactPair(seat,weights[2*j+1],manifold=>{
              for(let k=0;k<manifold.numContacts();k++) {
                const v=Math.max(0,manifold.contactImpulse(k));
                support.forceSum+=v*hz;
                if(v>0) support.minNormalZ=Math.min(support.minNormalZ,Math.abs(manifold.normal().z));
              }
            });
            support.wrongImpulse=Math.max(support.wrongImpulse,...[blade,shaft,follower,
              pad,rodCollider,...weights.filter((_,k)=>k!==2*j+1)].filter(Boolean)
              .map(part=>impulse(w,seat,part)));
          });
        }
        continue;
      }
      if(quasi) {
        const index=Math.floor((i-1)/(loadStage*hz));
        if(t-index*loadStage>=1.1) {
          const row=loads[index];
          row.n++;row.angleSum+=angle;row.forceSum+=push*hz;
          row.springSum+=returnForce;row.gapSum+=gap;
          row.minAngle=Math.min(row.minAngle,angle);
          row.maxAngle=Math.max(row.maxAngle,angle);
          row.minGap=Math.min(row.minGap,gap);
          row.pinError=Math.max(row.pinError,...errors);
        }
        continue;
      }
      const window=inHold(phase);
      if(window>=0) {
        const r=reads[2*(Math.floor(t/period)-1)+window];
        r.minAngle=Math.min(r.minAngle,angle);
        r.minStroke=Math.min(r.minStroke,stroke);
        r.maxImpulse=Math.max(r.maxImpulse,push);
      }
      if(i%(hz/20)===0) sampled.push({t,h,angle,stroke,push,gap,errors,...(usePreload?{returnForce}: {})});
    }
    if(seatCase?.static) {
      const {forceSum,...record}=support;
      return {...record,force:forceSum/support.n};
    }
    if(quasi) return {hz,cutGateSpring,loads:loads.map(({n,angleSum,forceSum,springSum,gapSum,...row})=>
      ({...row,n,angle:angleSum/n,force:forceSum/n,spring:springSum/n,gap:gapSum/n}))};
    const common=outsideAngle<=rad(5)&&outsideStroke<=eps&&maxPinError<=eps
      &&maxOverlap<=eps&&minAwayGap>0&&wrongImpulse===0&&maxStroke<=motionLimit;
    const driven=reads.every(r=>r.maxImpulse>1e-7&&r.minStroke>=.0085);
    const passed=common&&(mode==='pad-cut'? peakImpulse===0&&maxAngle<=rad(5)&&maxStroke<=eps
      :mode==='rod-cut'? driven&&maxAngle<=rad(5)
      :driven&&maxAngle<=rad(85)&&reads.every(r=>r.minAngle>=rad(75)));
    return {hz,mode,passed,reads,maxAngle,maxPinError,maxStroke,maxOverlap,
      outsideAngle,outsideStroke,minAwayGap,wrongImpulse,peakImpulse,sampled,
      ...(startSweep||setbackSweep ? {startTrace:{q0,clearance,...startTrace}} : {})};
  } finally {w.free();}
}
const results=setbackSweep ? [960,1920].flatMap(hz=>[0,.00015].map(setback=>({
  hz,setback,
  static:[false,true].flatMap(cut=>[false,true].map(loaded=>({cut,loaded,...run(
    hz,'solid',true,false,true,{static:true,cut,loaded,clearStart:true,setback})}))),
  dynamic:['solid','pad-cut','rod-cut'].map(mode=>
    run(hz,mode,true,false,true,{clearStart:true,setback})),
}))) : startSweep ? [960,1920].flatMap(hz=>[false,true].flatMap(clearStart=>
  ['solid','pad-cut','rod-cut'].map(mode=>run(hz,mode,true,false,true,{clearStart})) ))
  : seatSweep ? [960,1920].map(hz=>({
  hz,
  static:[false,true].flatMap(cut=>[false,true].map(loaded=>
    ({cut,loaded,...run(hz,'solid',true,false,true,{static:true,cut,loaded})}))),
  dynamic:['solid','pad-cut','rod-cut'].map(mode=>run(hz,mode,true,false,true,{})),
})) : resetSweep ? [960,1920].flatMap(hz=>
  ['solid','pad-cut','rod-cut','follower-cut'].map(mode=>run(hz,mode,true,false,true)),
) : balanceSweep ? [960,1920].map(hz=>({
  hz,
  static:[false,true].map(balanced=>({balanced,...run(hz,'solid',true,true,balanced)})),
  dynamic:[false,true].flatMap(balanced=>['solid','pad-cut','rod-cut'].map(mode=>
    ({balanced,...run(hz,mode,false,false,balanced)}))),
})) : loadSweep ? [960,1920].map(hz=>({
  hz, static:[false,true].map(cut=>run(hz,'solid',cut,true)),
  dynamic:[false,true].map(cut=>({...run(hz,'solid',cut),cutGateSpring:cut})),
})) : [960,1920].flatMap(hz=>['solid','pad-cut','rod-cut'].map(mode=>run(hz,mode)));
console.log(JSON.stringify(results,null,2));
