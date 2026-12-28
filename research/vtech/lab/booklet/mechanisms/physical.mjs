// Read-only measurement adapters around the three existing Rapier worlds.
// Units in the view are 40 mm cells. Solver inputs stay in their native units.
import {assemblies, materials, checkInput} from './assembly.mjs';
import {createMerge} from '../merge/dynamics.mjs';
import {createM18,trayProfile} from '../m18/dynamics.mjs';
import {createLab, initPhysics} from '../../m56/physics.mjs';
import {PITCH,RADIUS,colors} from '../../m56/catalog.mjs';
import {observedPort} from '../../m56/trial-receipt.mjs';
import settings from '../../m56/basin-protocol.json' with {type:'json'};

const inCells = xyz => xyz.map(n=>n/PITCH);
const position = body => inCells(Object.values(body.translation()));
const barrelSettings = {balance:2.5,balanceY:-.35,tilt:1.45,lip:.25,friction:.1,receiver:true,receiverY:-2.1};
const side = inlet => inlet==='left' ? -1 : 1;

async function makeMerge(cut) {
  const sim = await createMerge({boundaryOnly:true,omitRail:cut ? side(cut.from.split('/')[1].split('.')[0]) : null});
  const geometry = sim.shapes.map(s => ({
    id:'merge0/'+(s.owner==='M-03'?'bowl':s.owner.split(' ')[0]),color:s.color,
    position:inCells(s.position),rotation:s.rotation,size:s.shape.size && inCells(s.shape.size),
    vertices:s.shape.vertices && inCells(s.shape.vertices),indices:s.shape.indices
  }));
  let active;
  return {
    geometry, radius:.25,
    drop(m,inlet) {active=m; sim.drop(side(inlet),0,.14,m==='C'?.004:.002)},
    step(elapsed) {
      sim.step();
      if (!sim.ready) return elapsed>=7000 ? {status:'fail',cause:'deadline',position:sim.position} : null;
      const event = sim.events.at(-1);
      const exit = event.kind==='out' && event.velocity[1]<0 ? 'out' : null;
      return {status:exit?'pass':'fail',exit,event};
    },
    snapshot(){return {balls:sim.position?[{material:active,position:inCells(sim.position)}]:[]}},
    dispose:()=>sim.dispose()
  };
}

async function makeBarrel(cut) {
  const sim = await createM18({...barrelSettings,omitReceiver:!!cut});
  const geometry = sim.geometry.map(s => ({
    id:s.moving?'B/tray':'B/receiver',moving:s.moving,color:s.moving?'#81b44e':'#3479bd',
    position:s.center,roll:s.angle,size:s.half.map(n=>2*n)
  }));
  let first=0, count=0;
  return {
    geometry,radius:.25,display:{'B/tray':trayProfile(sim.p)},
    drop(m){if (!count) first=sim.balls.length; count++; sim.drop(materials[m])},
    step(elapsed) {
      sim.step();
      if (elapsed < (count===1?1440:2880)) return null;
      const balls = sim.balls.slice(first);
      const {angle,angularVelocity} = sim;
      const settled = Math.abs(angle)<.05 && Math.abs(angularVelocity)<.15;
      const state = {balls,angle,angularVelocity,settled};
      if (count===1) {
        const [x,y,z] = balls[0].position;
        const held = !balls[0].exit && x>=-.99 && x<=1.25 && Math.abs(z)<=.59 && y>=-.14 && y<=.8;
        return {...state,status:held && settled ? 'waiting' : 'fail',held};
      }
      const pass = settled && balls.every(b=>b.exit?.correct);
      if (pass) {sim.clearExited(); count=0}
      return {...state,status:pass?'pass':'fail',exit:pass?'out':null};
    },
    snapshot(){return {pose:sim.trayPose,balls:sim.balls.slice(first).filter(b=>b.position)
      .map(b=>({material:b.type==='metal'?'C':'B',position:b.position}))}},
    dispose:()=>sim.dispose()
  };
}

async function makeSorter(cut,fieldOff) {
  await initPhysics();
  const p=settings.center, lab=createLab('m56',{sourceHandoff:'b01',...p});
  lab.field=fieldOff?0:p.field;
  lab.sigma=p.sigma;
  const bed = lab.strip.p(lab.strip.span,0)[1] - p.receiverClearance;
  const owners = {'M-56':'X/strip','T-17':'X/near','B-01':'X/far'};
  const owner = label=>owners[label.slice(0,4)];
  const omitted = cut?.to.split('.')[0];
  // Ablation removes the receiver before launch. It leaves the original
  // end-plane observer, the launch and the external force law intact.
  if (cut) for (const [handle,label] of lab.colliderLabels)
    if (owner(label)===omitted) lab.world.removeCollider(lab.world.getCollider(handle),true);
  // Keep the actual modeled strip, molded ribs and end clips. The standalone
  // fixture's support towers and test bench are outside this room component.
  const display = Object.groupBy(lab.shapes.filter(s=>s.kind==='box' && owner(s.id) &&
    owner(s.id)!==omitted && (s.physical || owner(s.id)==='X/strip')),s=>owner(s.id));
  const geometry = Object.values(display).flat().filter(s=>s.physical)
    .map(s=>({id:owner(s.id),color:colors[s.color],position:s.p,size:s.size,
      yaw:s.rotation?.[0]??0,roll:s.rotation?.[1]??s.rot??0}));
  let previous;
  return {
    geometry,display,radius:RADIUS,
    drop(m) {
      if (!lab.drop(materials[m],p.speed)) throw Error('Inlet refused');
      previous=position(lab.balls[0].body);
    },
    step(elapsed) {
      lab.step();
      const b=lab.balls[0], q=position(b.body);
      const port=observedPort(previous,q,b.body.linvel().x,bed,p);
      previous=q;
      if (!port && elapsed<3840 && !b.escaped) return null;
      const exit=port==='near'?'helper':port==='far'?'control':null;
      const correct=exit===(b.material==='metal'?'control':'helper');
      const record={status:correct?'pass':'fail',exit,port,position:q,velocity:Object.values(b.body.linvel()),farEnvelope:b.seen};
      if (port) {
        lab.world.removeRigidBody(b.body);
        lab.balls.shift();
      }
      return record;
    },
    snapshot(){return {balls:lab.balls.map(b=>({material:b.material==='metal'?'C':'B',position:position(b.body)}))}},
    dispose:()=>lab.free()
  };
}

export async function createPhysical(name, {cut=null,fieldOff=false}={}) {
  const board=assemblies[name], edge=board.edges.find(e=>e.from===cut);
  if (cut && !edge) throw Error('Unknown cut '+cut);
  const rig=await ({merge:makeMerge,barrel:makeBarrel,magnetic:makeSorter})[name](edge,fieldOff);
  const ids=new Set(rig.geometry.map(s=>s.id));
  if (!edge && (board.children.some(c=>!ids.has(c.id)) || ids.size!==board.children.length))
    throw Error('Candidate collider inventory differs from wiring');
  const history=[];
  let status='ready',tick=0,started=0,waiting=null,material,inlet;
  return {
    geometry:rig.geometry,display:rig.display,radius:rig.radius,history,snapshot:rig.snapshot,dispose:rig.dispose,
    get tick(){return tick},get status(){return status},get waiting(){return waiting},
    drop(m,i='in') {
      if (status==='running'||status==='fail') throw Error('Not ready');
      checkInput(board,m,i,waiting);
      rig.drop(m,i);
      started=tick; material=m; inlet=i; status='running';
    },
    step() {
      if (status!=='running') return;
      const event=rig.step(++tick-started);
      if (!event) return;
      status=event.status;
      history.push({material,inlet,tick,elapsed:tick-started,...event});
      waiting=status==='waiting'?material:null;
    }
  };
}
