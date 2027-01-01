import {sampledTransfer} from '../mechanics/sampled-transfer.js';
import {samples} from '../mechanics/samples.js';
import {Component} from '../component.js';
import {multiply,yawRotation} from '../geometry/transforms.js';
const nominal = sampledTransfer(samples['ferry'], {driven: true});
// Square the discharge end to the next track. In the inclined wheel's
// frame a square-cut wall otherwise projects past the outlet near its top.
function flushEnd({shape,rotation,position},reach) {
  const [x,y,z,w]=rotation;
  const forward=[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)];
  const vertices=[],indices=[];
  for(let i=0;i<8;i++) {
    const [a,b,c]=shape.size.map((v,j)=>v*(((i>>j)&1)-.5));
    const end=(reach-position[0]-b*forward[1]-c*forward[2])/forward[0];
    vertices.push(a*forward[0]>0?end:a,b,c);
  }
  for(const [a,b,c,d] of [[0,4,6,2],[1,3,7,5],[0,1,5,4],[2,6,7,3],[0,2,3,1],[4,5,7,6]])
    indices.push(a,b,c,a,c,d);
  return {kind:'trimesh',vertices,indices};
}

// Eight-pocket continuously driven rotor. Dimensions/contact geometry are estimates.
// Visual references: archived VTech Ultimate manual p.6 and images/wheel-closeup.jpg.
export function ferry({
  expectedDuration=5, geometry, clearance=geometry?.cubePitch ? .010 : null,
  transportSource='src/components/ferry.js',
}={}) {
  const {tilt=-.18,ringRadius=.055,rise=.06,reach=.18,intake=.075,friction=.002}=geometry??{};
  const depth=.038,pocketRadius=.016,outerRadius=geometry?ringRadius+.022:.077,period=8;
  const baseRotation=multiply(yawRotation(-Math.PI/2),[Math.sin(tilt/2),0,0,Math.cos(tilt/2)]);
  const orient=p=>{
    const [x,y,z]=p,c=Math.cos(tilt),s=Math.sin(tilt);
    return [-s*y-c*z,c*y-s*z,x];
  };
  const input=orient([0,-ringRadius-pocketRadius,intake]);
  const world=p=>orient(p).map((v,i)=>v-input[i]);
  // The unmodified installation gains 60 mm over 180 mm of horizontal travel.
  const target=[reach,rise,0],c=Math.cos(tilt),s=Math.sin(tilt);
  const discharge=[0,-ringRadius-pocketRadius-s*target[0]+c*target[1],intake-c*target[0]-s*target[1]];
  if(geometry && (![tilt,ringRadius,rise,reach,intake,friction].every(Number.isFinite)
      || rise<=0 || reach<=0 || friction<0 || intake<=.021 || discharge[2]>=-.028
      || ringRadius*Math.sin(Math.PI/8)<=pocketRadius+.004
      || discharge[1]>=ringRadius-pocketRadius))
    throw Error('Infeasible pocket wheel or discharge geometry');
  const out=target;
  const children=[];
  for(let pocket=0;pocket<8;pocket++) {
    const angle=pocket*Math.PI/4,center=[ringRadius*Math.sin(angle),-ringRadius*Math.cos(angle),0];
    for(let i=0;i<16;i++) {
      const a=2*Math.PI*i/16;
      children.push({position:[center[0]+(pocketRadius+.002)*Math.cos(a),center[1]+(pocketRadius+.002)*Math.sin(a),0],
        rotation:[0,0,Math.sin(a/2),Math.cos(a/2)],shape:{kind:'box',size:[.004,2*(pocketRadius+.002)*Math.tan(Math.PI/16)+.0005,depth]}});
    }
  }
  // Close the gap between adjacent pockets on larger discs. Each
  // spoke ends inside the outer rim and clears both pocket apertures.
  const spoke=geometry?ringRadius+.015:.06;
  const span=geometry?2*(ringRadius*Math.sin(Math.PI/8)-pocketRadius)-.001:.015;
  const rim=geometry?outerRadius-.002:.075;
  for(let i=0;i<8;i++) {
    const a=i*Math.PI/4+Math.PI/8;
    children.push({position:[spoke/2*Math.cos(a),spoke/2*Math.sin(a),0],rotation:[0,0,Math.sin(a/2),Math.cos(a/2)],shape:{kind:'box',size:[spoke,span,depth]}});
  }
  for(let i=0;i<48;i++) {
    const a=2*Math.PI*i/48;
    children.push({position:[rim*Math.cos(a),rim*Math.sin(a),0],rotation:[0,0,Math.sin(a/2),Math.cos(a/2)],shape:{kind:'box',size:[.004,2*rim*Math.tan(Math.PI/48)+.0003,depth]}});
  }
  const fixed=[];
  const box=(id,position,size,rotation=[0,0,0,1],color='#086bc1')=>fixed.push({id,position:world(position),rotation:multiply(baseRotation,rotation),motion:'fixed',shape:{kind:'box',size},friction:id.startsWith('in-')?friction:.25,restitution:0,color});
  // Rear retention plate stops below the top pockets, leaving the discharge open.
  if (geometry) {
    // Keep fixed parts clear of the 38 mm deep turning disk. The rear
    // wall holds a marble in its pocket up to the edge of the catch tray.
    const low=-outerRadius, high=discharge[1]+.002;
    box('retainer',[0,(high+low)/2,-.024],[2*outerRadius,high-low,.008],[0,0,0,1],'#f6bf26');
    const length=intake-.021, z=(intake+.021)/2;
    box('in-floor',[0,-ringRadius-pocketRadius-.004,z],[.076,.008,length]);
  } else {
    box('retainer',[0,-.028,-.024],[.16,.092,.008],[0,0,0,1],'#f6bf26');
    box('in-floor',[0,-.075,.0375],[.076,.008,.075]);
  }

  // The pockets travel toward -X at the intake. End that guide early
  // to give a partly seated ball room to move with the rim.
  // Clearance is the axial gap to the nearest corner, including yaw.
  // null reconstructs the unrelieved guide for archived experiments.
  const tip=geometry ? .021 : .015, taper=geometry ? .018 : .020;
  const run=intake-tip, angle=Math.atan2(taper,run);
  const halfWall=.002, trim=clearance===null ? 0 : depth/2+clearance+halfWall*Math.sin(angle)-tip;
  if(clearance!==null && (!Number.isFinite(clearance) || clearance<.003 || clearance>=.0216 || trim>=run))
    throw Error('Invalid wheel inlet clearance');
  for(const side of [-1,1]) {
    const center=[side*(geometry ? .023 : .026),geometry ? -ringRadius-pocketRadius+.018 : -.053,(intake+tip)/2];
    const size=[2*halfWall,.044,Math.hypot(run,taper)];
    box('in-wall'+side,center,size,yawRotation(side*angle));
    if(side===-1 && trim) {
      // Shift by half the cut along the guide to leave the mating end fixed.
      const wall=fixed.at(-1), delta=orient([-.5*trim*Math.tan(angle),0,.5*trim]);
      wall.position=wall.position.map((v,i)=>v+delta[i]);
      wall.shape.size[2]-=trim/Math.cos(angle);
    }
  }
  // Broad rear catch tray, tapering to one standard-width outlet.
  const start=geometry?-.028:-.024;
  const funnelLength=start-discharge[2],trayZ=(discharge[2]+start)/2,wide=geometry?ringRadius+.014:.065,narrow=.03;
  box('out-floor',[0,discharge[1]-.004,trayZ],[2*wide,.008,funnelLength]);
  for(const sign of [-1,1]) {
    const dx=sign*(narrow-wide),dz=-funnelLength,angle=Math.atan2(-dz,dx);
    box(`out-wall${sign}`,[sign*(wide+narrow)/2,discharge[1]+.025,trayZ],[Math.hypot(dx,dz),.05,.006],yawRotation(angle));
    const wall=fixed.at(-1);
    if(geometry?.trim)wall.shape=flushEnd(wall,reach);
  }
  const dimensions={length:out[0],drop:-out[1],width:.06,wallHeight:.06,
    inletClearance:clearance ?? tip-depth/2-halfWall*Math.sin(angle)};
  if(geometry?.cubePitch!==undefined) {
    const cubePitch=geometry.cubePitch;
    if(!Number.isFinite(cubePitch)||cubePitch<=0||rise!==3*cubePitch||reach!==5*cubePitch)
      throw Error('Expected five levels forward and three levels up');
    Object.assign(dimensions,{cubePitch,riseLevels:3});
  }
  return new Component({name:'FerryElevator', stockProfile: 'FerryElevator',optimization:{transparent:true,lift:true},expectedDuration,elevation:'rise',subdivisions:16,
    presentation: {
      traceColor: 'blue',
      transport: {
        source: transportSource,
        transition: `Raise the same marble ${-1000 * dimensions.drop} mm from intake to outlet.`,
        state: 'No logical memory. The eight-pocket rotor turns continuously, even between arrivals.',
      },
    },
    transfer: !geometry && clearance === null ? nominal : undefined,
    fixture:{point:[.02,0,0], clearance:.001, timeout:20, allowMissedPlane:true},
    ports:{in:{direction:'input',position:[0,0,0],normal:[-1,0,0],up:[0,1,0]},out:{direction:'output',position:out,normal:[1,0,0],up:[0,1,0]}},
    evidence:{status:'approximate',source:'VTech Ultimate manual p.6; references/vtech/images/wheel-closeup.jpg',
      scope:geometry?'Experimental three-level wheel. Ring radius, approach, discharge and friction require measurement.':'Eight-pocket blue rotor and yellow motor housing, continuously rotating. Estimated dimensions and retention/discharge geometry; not a measured replica.',
      dimensions,path:[[0,0,0],out]},
    semantic({input,marble}) {if(input!=='in'||!marble?.id)throw new Error('Elevator accepts its in port');return {output:'out',marble:structuredClone(marble)};},
    physical(id) {
      const position=world([0,0,0]);
      const rotor={id:`${id}/rotor`,motion:'kinematic',position,rotation:baseRotation,shape:{kind:'compound',children},
        drive:{kind:'rotation',position,rotation:baseRotation,angularSpeed:-2*Math.PI/period},
        friction,restitution:0,color:'#076cc0',visual:{kind:'pocket-wheel',radius:outerRadius,pocketRadius,ringRadius,depth}};
      // The enlarged rotor leaves the housing beneath the feed chute.
      const d=intake-.021,h=.35*d;
      const motor=geometry
        ? {position:world([0,-ringRadius-pocketRadius-.008-h/2,(intake+.021)/2-.18*d]),size:[.095,h,d]}
        : {position:world([0,-.065,0]),size:[.095,.08,.075]};
      return {units:'m-kg-s',gravity:[0,-9.81,0],bodies:[rotor,...fixed.map(b=>({...b,id:`${id}/${b.id}`}))],
        visuals:[{kind:'motor-base',position:motor.position,rotation:baseRotation,size:motor.size}]};
    }});
}
