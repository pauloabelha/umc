import {Component} from '../../component.js';
import {Composition} from '../../composition.js';
import {Circuit} from '../../circuit.js';
import {CELL_SIZE as u} from '../../lattice.js';
import {straightTrack} from '../../components/straight-track.js';
import {curveTrack} from '../../components/curve-track.js';
import {ferry} from '../../components/ferry.js';
import {ramp} from '../../components/ramp.js';
import {incrementRegister} from '../increment-register.js';
import {liftInlets, seamBody} from './ferry-seam.js';
import {returnRoute} from './return-channel.js';

// Exact intact B research fixtures. Geometry/ports use calibrated physical
// poses. This is not the semantic lattice counter, or a stock-kit assembly.
export function closedCounterFixture(initial=0) {
  const {circuit:prefix}=incrementRegister({bits:2,value:BigInt(initial)});
  const instances=[...prefix.instances], connections=[...prefix.connections], docks=[];
  function lane(id,start,port,parts) {
    let from=start, output=port, position=prefix.port(start,port).position;
    for(const [n,[definition,yaw]] of parts.entries()){
      const piece=definition.instantiate(n===parts.length-1?id:id+'-'+n,{position,yaw});
      const [x,y,z]=definition.ports.out.position, c=Math.cos(yaw), q=Math.sin(yaw);
      position=position.map((v,i)=>v+[c*x+q*z,y,-q*x+c*z][i]);
      instances.push(piece);
      connections.push({from:{component:from,port:output},to:{component:piece.id,port:'in'}});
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
      box('floor',[Math.hypot(span,u),.004,zHigh-zLow+.008],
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
  if(ports.out.position.some((v,i)=>Math.abs(v-liftInlets[0][i])>1e-10))throw Error('first pose mismatch');
  const wheel=ferry();
  const outPort = index => liftInlets[index].map((v,i)=>v+[-.18,.06,0][i]);
  const connect = (from, output, to, port='in') =>
    connections.push({from:{component:from,port:output},to:{component:to,port}});
  const inputPort={direction:'input',normal:[1,0,0],up:[0,1,0]};
  const outputPort={direction:'output',normal:[-1,0,0],up:[0,1,0]};
  instances.push(wheel.instantiate('lift',{position:liftInlets[0],yaw:Math.PI}));
  connect('collector','out','lift');
  for(let tier=1;tier<liftInlets.length;tier++){
    const prior=tier===1?'lift':`lift${tier}`;
    const seamId=tier===1?'seam':`seam${tier}`;
    const liftId=`lift${tier+1}`;
    const bridge=new Component({name:'BeveledFerrySeam',elevation:'fall',expectedDuration:1,
      ports:{in:{...inputPort,position:outPort(tier-1)},out:{...outputPort,position:liftInlets[tier]}},
      evidence:{scope:'Passive width-extended experimental support; no detachable connector validation.'},
      semantic({marble}){return {marble,output:'out'};},
      physical(id){return {bodies:[seamBody(`${id}/plate`,tier-1)]};}});
    instances.push(bridge.instantiate(seamId),wheel.instantiate(liftId,{position:liftInlets[tier],yaw:Math.PI}));
    connect(prior,'out',seamId);
    connect(seamId,'out',liftId);
  }
  const open=new Circuit(instances,{connections});
  const route=returnRoute(open.port('lift4','out').position,open.port('bit-0','in').position);
  const returnChannel=route.component.instantiate('passive-return');
  instances.push(returnChannel);
  connect('lift4','out','passive-return');
  connect('passive-return','out','bit-0');
  const split = instances.findIndex(i=>i.id==='lift');
  const composition=new Composition('Closed two-bit counter (experimental)',[
    Composition.fromInstances('Carry and three-outlet collector',instances.slice(0,split)),
    Composition.fromInstances('Four powered ferries and passive seams',instances.slice(split,-1)),
    Composition.leaf(returnChannel),
  ]);
  const circuit=new Circuit(instances,{connections,composition});
  const entry=circuit.port('bit-0','in'), radius=.011;
  const position=entry.position.map((v,i)=>v+entry.up[i]*(radius+.002)-entry.normal[i]*.005);
  return {circuit,route,docks,marble:{id:'counter-ball',radius,mass:.005,position},instance:instances[0]};
}
