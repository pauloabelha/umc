// Read-only measurement adapters around the three existing Rapier worlds.
// Units in the view are 40 mm cells. Solver inputs stay in their native units.
import {materials, admittedTypes, checkInput} from './assembly.mjs';
import {device} from '../library/device.mjs';
import {createMerge} from '../merge/dynamics.mjs';
import {createM18, trayProfile, broadMouthSettings, barrelGeometry, inTray} from '../m18/dynamics.mjs';
import {createLab, initPhysics} from '../../m56/physics.mjs';
import {PITCH,RADIUS,colors} from '../../m56/catalog.mjs';
import {observedPort} from '../../m56/trial-receipt.mjs';
import settings from '../../m56/basin-protocol.json' with {type:'json'};

const inCells = xyz => xyz.map(n=>n/PITCH);
const position = body => inCells(Object.values(body.translation()));
const side = inlet => inlet==='left' ? -1 : 1;

export async function makeMerge({component, cut}) {
  const omitRail = cut ? side(cut.to.split('.')[1]) : null;
  const sim = await createMerge({id:component.id, boundaryOnly:true, omitRail});
  const {geometry}=sim;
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

export async function makeBarrel({component, cut}) {
  const sim = await createM18({...broadMouthSettings,omitReceiver:!!cut});
  const tray = component.probe.store;
  const receiver = component.children.find(child => child.id !== tray).id;
  const geometry = barrelGeometry(sim).map(s => ({...s, id:s.moving ? tray : receiver}));
  let first=0, count=0;
  return {
    geometry,radius:sim.p.marbleRadius,inlet:sim.port.in,display:{[tray]:trayProfile(sim.p)},
    drop(m){if (!count) first=sim.balls.length; count++; sim.drop(materials[m])},
    step(elapsed) {
      sim.step();
      if (elapsed < (count===1?1440:2880)) return null;
      const balls = sim.balls.slice(first);
      const {angle,angularVelocity} = sim;
      const settled = Math.abs(angle)<.05 && Math.abs(angularVelocity)<.15;
      const state = {balls,angle,angularVelocity,settled};
      if (count===1) {
        const held = !balls[0].exit && inTray(balls[0].position);
        return {...state,status:held && settled ? 'waiting' : 'fail',held};
      }
      const pass = settled && balls.every(b=>b.exit?.correct);
      if (pass) {sim.clearExited(); count=0}
      return {...state,status:pass?'pass':'fail',exit:pass?'out':null};
    },
    snapshot(){return {pose:sim.trayPose,balls:sim.balls.slice(first).filter(b=>b.position&&!b.exit?.correct)
      .map(b=>({material:b.type==='metal'?'C':'B',position:b.position}))}},
    dispose:()=>sim.dispose()
  };
}

export async function makeSorter({component, cut, fieldOff}) {
  await initPhysics();
  const p=settings.center, lab=createLab('m56',{sourceHandoff:'b01',...p});
  lab.field=fieldOff?0:p.field;
  lab.sigma=p.sigma;
  const bed = lab.strip.p(lab.strip.span,0)[1] - p.receiverClearance;
  const owners = Object.fromEntries(component.children.map(child => [child.kind, child.id]));
  const owner = label=>owners[label.slice(0,4)];
  const omitted = cut?.to.split('.')[0];
  // Ablation removes the receiver before launch. It leaves the original
  // end-plane observer, the launch and the external force law intact.
  if (cut) for (const [handle,label] of lab.colliderLabels)
    if (owner(label)===omitted) lab.world.removeCollider(lab.world.getCollider(handle),true);
  // Keep the actual modeled strip, molded ribs and end clips. The standalone
  // fixture's support towers and test bench are outside this room component.
  const display = Object.groupBy(lab.shapes.filter(s=>s.kind==='box' && owner(s.id) &&
    owner(s.id)!==omitted && (s.physical || owner(s.id)===owners['M-56'])),s=>owner(s.id));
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

// Compatibility entry point for archived experiments. Consumers of an
// existing definition call its physics method directly.
export const createPhysical = (name, options) => device(name).physics(options);

export async function installDevice(component, open, {cut = null, fieldOff = false} = {}) {
  const edge = cut == null ? null : component.compile().links.find(l => l.wire.from === cut)?.wire;
  if (cut != null && !edge) throw Error('Unknown cut ' + cut);
  const rig = await open({component, cut: edge, fieldOff});
  try {
    const owners = new Set(rig.geometry.map(shape => shape.id));
    if (!edge && (component.children.some(child => !owners.has(child.id)) || owners.size !== component.children.length))
      throw Error('Candidate collider inventory differs from wiring');
    const session = observe(component, rig);
    // A resident is a real preparation drop. Starting the solver empty would
    // silently change the retained state declared by the component.
    const held = Object.values(component.initialState().children).flatMap(child => child.held);
    for (const marble of held) {
      session.drop(marble.material);
      while (session.status === 'running') session.step();
      if (session.status !== 'waiting') throw Error('Cannot initialize retained marble');
    }
    return session;
  } catch (error) {
    rig.dispose();
    throw error;
  }
}

function observe(component, rig) {
  const history = [];
  let status = 'ready', tick = 0, started = 0, waiting = null, material, inlet, closed = false;
  function ensureOpen() {
    if (closed) throw Error('Session closed');
  }
  return {
    component, history, geometry:rig.geometry, display:rig.display, inlet:rig.inlet, radius:rig.radius,
    snapshot() { ensureOpen(); return rig.snapshot(); },
    dispose() {
      if (!closed) rig.dispose();
      closed = true;
    },
    get tick() { return tick; },
    get status() { return status; },
    get waiting() { return waiting; },
    canDrop(material, inlet) {
      return !closed && status !== 'running' && status !== 'fail' &&
        component.inputs.includes(inlet) && admittedTypes(waiting).includes(material);
    },
    drop(m, i = component.inputs.length === 1 ? component.inputs[0] : undefined) {
      ensureOpen();
      if (status === 'running' || status === 'fail') throw Error('Not ready');
      checkInput(component, m, i, waiting);
      rig.drop(m, i);
      started = tick;
      material = m;
      inlet = i;
      status = 'running';
    },
    step() {
      ensureOpen();
      if (status !== 'running') return;
      const event = rig.step(++tick - started);
      if (!event) return;
      status = event.status;
      history.push({material, inlet, tick, elapsed:tick-started, ...event});
      waiting = status === 'waiting' ? material : null;
    },
  };
}
