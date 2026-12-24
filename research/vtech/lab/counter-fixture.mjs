// Extracted without changing assembly geometry from counter-first-return-taper/replay.mjs,
// SHA-256 4c91eb4ec60a1418ee26c924dbfa62786d5f2a1cf6942eb0ecb1e516cc80caf5.
// Browser-safe entry point; the historical replay remains intact.
import {plate,first,second,third,thirdPlate,fourth,fourthPlate} from '../../shared-toggle/counter-fourth-ferry/tier.mjs';
import {returnRoute} from '../../shared-toggle/counter-first-return-taper/route.mjs';
import {incrementRegister} from '../../../src/machine/increment-register.js';
import {Component} from '../../../src/component.js';
import {Circuit} from '../../../src/circuit.js';
import {ferry} from '../../../src/components/ferry.js';
import {ramp} from '../../../src/components/ramp.js';
import {straightTrack} from '../../../src/components/straight-track.js';
import {curveTrack} from '../../../src/components/curve-track.js';
import {CELL_SIZE as u} from '../../../src/lattice.js';
export function makeCounterFixture(initial=0,control='intact'){
  const {circuit:prefix}=incrementRegister({bits:2,value:BigInt(initial)});
  const cut=control==='approach-cut';
  const instances=[...prefix.instances], connections=[...prefix.connections], docks=[];
  const expected=initial%2===0?'low':initial===1?'high-left':'high-right';
  function lane(id,start,port,parts) {
    let from=start, output=port, position=prefix.port(start,port).position;
    for(const [n,[definition,yaw]] of parts.entries()){
      const piece=definition.instantiate(n===parts.length-1?id:id+'-'+n,{position,yaw});
      const [x,y,z]=definition.ports.out.position, c=Math.cos(yaw), q=Math.sin(yaw);
      position=position.map((v,i)=>v+[c*x+q*z,y,-q*x+c*z][i]);
      if(!(cut&&id===expected&&n===0)) instances.push(piece);
      if(!(cut&&id===expected&&n<=1)) connections.push({from:{component:from,port:output},to:{component:piece.id,port:'in'}});
      from=piece.id;output='out';
    }
    docks.push(id);
  }
  const line=length=>straightTrack({length:length*u,smoothEnds:true});
  lane('low','bit-0','left',[[ramp({length:3*u,drop:u}),Math.PI],[line(2),Math.PI]]);
  lane('high-left','bit-1','left',[[line(6),Math.PI],[line(2),Math.PI]]);
  const straight=line(11);
  const guide=new Component({...straight,physical(id) {
    const geometry=straight.physical(id);
    // Local negative z is the high-right track's outer wall.
    const x=8*u, length=3*u, outer=-.032, inner=-.023, rise=inner-outer;
    const angle=-Math.atan2(rise,length);
    geometry.bodies.push({id:id+'/recenter-guide',motion:'fixed',position:[x+length/2,.025,(outer+inner)/2],
      rotation:[0,Math.sin(angle/2),0,Math.cos(angle/2)],shape:{kind:'box',size:[Math.hypot(length,rise),.05,.004]},
      friction:.2,restitution:0,color:'#e7a82a'});
    return geometry;
  }});
  lane('high-right','bit-1','right',[[curveTrack({radius:u}),0],[curveTrack({radius:u}),-Math.PI/2],
    [guide,Math.PI]]);
  const assembly=new Circuit(instances,{connections});
  const span=16*u, funnel=12*u, x=-5*u, zLow=u, zHigh=7*u, zEnd=2*u;
  const ports=Object.fromEntries(docks.map(name=>{
    const p=assembly.port(name,'out');
    return [name,{direction:'input',position:p.position,normal:[1,0,0],up:[0,1,0]}];
  }));
  ports.out={direction:'output',position:[x-span,-u,1.5*u],normal:[-1,0,0],up:[0,1,0]};
  const collector=new Component({name:'PassiveCollector',elevation:'fall',ports,expectedDuration:1,
    evidence:{scope:'Provisional common collector for mechanically tested 2-bit branch outputs.'},
    semantic({input,marble}){if(!docks.includes(input))throw Error('bad input');return {output:'out',marble};},
    physical(id){
      const bodies=[];
      const box=(name,size,position,rotation=[0,0,0,1])=>bodies.push({id:id+'/'+name,
        shape:{kind:'box',size},position,rotation,motion:'fixed',friction:.2,restitution:0,color:'#e7a82a'});
      const gradient=Math.atan2(u,span);
      if(control!=='floor-cut')box('floor',[Math.hypot(span,u),.004,zHigh-zLow+.008],
        [x-span/2+.002*Math.sin(gradient),-u/2-.002*Math.cos(gradient),(zHigh+zLow)/2],
        [0,0,Math.sin(gradient/2),Math.cos(gradient/2)]);
      function wall(name,xa,za,xb,zb){
        const a=Math.atan2(za-zb,xb-xa);
        box(name,[Math.hypot(xb-xa,zb-za)+.0002,.128,.004],[(xa+xb)/2,-.004,(za+zb)/2],
          [0,Math.sin(a/2),0,Math.cos(a/2)]);
      }
      wall('low-wall',x,zLow-.002,x-funnel,zLow+.004);
      wall('low-outfeed',x-funnel,zLow+.004,x-span,zLow+.004);
      wall('funnel-wall',x,zHigh+.002,x-funnel,zEnd-.004);
      wall('outfeed-wall',x-funnel,zEnd-.004,x-span,zEnd-.004);
      return {bodies};
    }});
  instances.push(collector.instantiate('collector'));
  for(const name of docks)connections.push({from:{component:name,port:'out'},to:{component:'collector',port:name}});
  if(ports.out.position.some((v,i)=>Math.abs(v-first[i])>1e-10))throw Error('first pose mismatch');
  const wheel=ferry();
  const approach={direction:'input',position:[first[0]-.18,first[1]+.06,first[2]],normal:[1,0,0],up:[0,1,0]};
  const discharge={direction:'output',position:second,normal:[-1,0,0],up:[0,1,0]};
  const bridge=new Component({name:'PassiveBeveledSeam',ports:{in:approach,out:discharge},
    elevation:'fall',expectedDuration:1,evidence:{scope:'counter-beveled-tandem research'},
    semantic({marble}){return {marble,output:'out'};},
    physical(id){return {bodies:[{id:id+'/plate',...plate}]};}});
  instances.push(wheel.instantiate('lift',{position:first,yaw:Math.PI}),bridge.instantiate('seam'),
    wheel.instantiate('lift2',{position:second,yaw:Math.PI}));
  connections.push({from:{component:'collector',port:'out'},to:{component:'lift',port:'in'}},
    {from:{component:'lift',port:'out'},to:{component:'seam',port:'in'}},
    {from:{component:'seam',port:'out'},to:{component:'lift2',port:'in'}});
  const thirdSeam=new Component({name:'ThirdBeveledSeam',expectedDuration:1,elevation:'fall',
    ports:{in:{...approach,position:[second[0]-.18,second[1]+.06,second[2]]},
      out:{...discharge,position:third}},evidence:{scope:'Counter second passive support seam'},
    semantic({marble}){return {marble,output:'out'};},
    physical(id){return {bodies:[{id:id+'/plate',...thirdPlate}]};}});
  instances.push(thirdSeam.instantiate('seam2'),wheel.instantiate('lift3',{position:third,yaw:Math.PI}));
  connections.push({from:{component:'lift2',port:'out'},to:{component:'seam2',port:'in'}},
    {from:{component:'seam2',port:'out'},to:{component:'lift3',port:'in'}});
  const fourthSeam=new Component({name:'FourthBeveledSeam',expectedDuration:1,elevation:'fall',
    ports:{in:{...approach,position:[third[0]-.18,third[1]+.06,third[2]]},
      out:{...discharge,position:fourth}},evidence:{scope:'Counter fourth lift support seam'},
    semantic({marble}){return {marble,output:'out'};},
    physical(id){return {bodies:control==='fourth-cut'?[]:[{id:id+'/plate',...fourthPlate}]};}});
  instances.push(fourthSeam.instantiate('seam3'),wheel.instantiate('lift4',{position:fourth,yaw:Math.PI}));
  connections.push({from:{component:'lift3',port:'out'},to:{component:'seam3',port:'in'}},
    {from:{component:'seam3',port:'out'},to:{component:'lift4',port:'in'}});
  const original=new Circuit(instances,{connections});
  const start=original.port('lift4','out'), reader=original.port('bit-0','in');
  const route=returnRoute(start.position,reader.position,control==='return-cut');
  instances.push(route.component.instantiate('passive-return'));
  connections.push({from:{component:'lift4',port:'out'},to:{component:'passive-return',port:'in'}},
    {from:{component:'passive-return',port:'out'},to:{component:'bit-0',port:'in'}});
  const circuit=new Circuit(instances,{connections});

  const inlet=circuit.port('bit-0','in'), mouths=docks.map(name=>[name,circuit.port(name,'out')]);
  const id='counter-ball', radius=.011, position=inlet.position.map((x,i)=>x+inlet.up[i]*(radius+.002)-inlet.normal[i]*.005);
  return {circuit,route,reader,mouths,marble:{id,radius,mass:.005,position},
    ports:[...mouths,['collector',circuit.port('collector','out')],['crest1',circuit.port('lift','out')],
    ['inlet2',circuit.port('seam','out')],['crest2',circuit.port('lift2','out')],
    ['inlet3',circuit.port('seam2','out')],['crest3',circuit.port('lift3','out')],
    ['inlet4',circuit.port('seam3','out')],['crest4',circuit.port('lift4','out')]]};
}
