// Candidate connection of the exact RF contract to two reused Shared Bits.
// All transport is real rigid-body simulation. The old custom passive Y
// is explicitly experimental; this is not the unmeasured stock T-16.
import {rfBit} from '../library/rf-bit.mjs';
import {unplace} from '../../../../../src/assembly.js';
import {Circuit} from '../../../../../src/circuit.js';
import {ramp} from '../../../../../src/components/ramp.js';
import {curveTrack} from '../../../../../src/components/curve-track.js';
import {straightTrack} from '../../../../../src/components/straight-track.js';
import {yawVector,add} from '../../../../../src/geometry/transforms.js';
import {initPhysics} from '../../m56/physics.mjs';
import {createWorld} from '../shared-physics/components.mjs';
import {placeRoom} from '../connected/placement.mjs';
import {bindBoard,junction,projectBoard,scopePlacement} from '../connected/contract.mjs';
import {jointCore,swappedTopology} from '../joint-room/contract.mjs';
import {confluence} from '../joint-room/confluence.mjs';
import {describeParts} from '../m08/assembly.mjs';
import {path as route} from '../connected/links.mjs';
import {mountRoute} from '../returns/lift.mjs';
import {machine} from '../connected/board.mjs';
import {compareTrace} from '../connected/comparison.mjs';

export const RF_PROFILE=Object.freeze({joinZ:1.5,shiftRadius:.135,shiftBranch:1,shiftBlind:-1,branchLead:.49,blindLead:1.22,returnRaise:0,returnDrop:0,returnRamp:0});
export function rfComponent(word, id) {
  if (!Number.isInteger(word) || word < 0 || word > 3) throw Error('Expected two poses');
  return rfBit(word & 1, (word >> 1) & 1, id);
}

// Place in a local frame first. Scope the occurrence separately, just as the
// shared rooms do for their return rails. A slash is valid in a logical ID.
function junctionCircuit(id, definition, placement) {
  const instance = definition.instantiate('J', placement);
  const scoped = id === instance.id ? instance : scopePlacement(instance, id);
  return new Circuit([scoped]);
}

export function rfCore(word, id) {
  const node = rfComponent(word, id);
  const children = node.children.map(child => {
    if (child.probe?.digits) {
      const pose = child.initialState().children[child.probe.digits[0][0]].value;
      return jointCore(pose, swappedTopology, [], child.id);
    }
    const circuit = junctionCircuit(child.id, confluence());
    return unplace(junction({id: child.id, exp: {circuit}}));
  });
  return projectBoard(node, {children});
}

function doglegToJoin(id,from,to,start,end,elbow){
  let at=start,yaw=-Math.PI/2,instances=[],connections=[];
  function put(name,component){
    const last=instances.at(-1),p=component.instantiate(id+'-'+name,{position:at,yaw});instances.push(p);
    if(last)connections.push({from:{component:last.id,port:'out'},to:{component:p.id,port:'in'}});
    at=add(at,yawVector(component.ports.out.position,yaw));
  }
  put('bend1',curveTrack({radius:elbow,turn:-90}));yaw+=Math.PI/2;
  put('bend2',curveTrack({radius:elbow,turn:90}));yaw-=Math.PI/2;
  put('down',ramp({length:end[2]-at[2],drop:at[1]-end[1]}));
  if(Math.hypot(...at.map((x,i)=>x-end[i]))>1e-8)throw Error('Detached Y→J route '+at+' vs '+end);
  return {id,from,to,exp:describeParts(new Circuit(instances,{connections}))};
}
export function rfLinks(component,rooms,opts={}){
  const [X,Y]=rooms,elbow=opts.elbow??.137;
  const origin=opts.origin??[0,0,0];
  const span=opts.joinSpan??.36;const z=(opts.joinZ??4.2)+origin[2];const h=(opts.joinHeight??-.35)+origin[1];
  const rightX=Y.ports.Lexit[0]+2*elbow;
  const def=confluence({span,length:opts.joinLength??.75,drop:.045,trim:false,reverse:true});
  const {id} = component.children.find(child => !rooms.some(room => room.id === child.id));
  const circ = junctionCircuit(id, def, {position: [rightX-span/2,h,z], yaw: -Math.PI/2});
  const join = {id, exp: describeParts(circ)};
  const p = name => circ.port(id, name).position;
  const all = new Map(rooms.flatMap(room =>
    Object.entries(room.ports).map(([port, point]) => [room.id + '.' + port, point])));
  for (const key of ['left', 'right', 'out']) all.set(id + '.' + key, p(key));

  // The layout specifies a shape per local rail. The component supplies
  // the actual endpoints, including the RF-bit's occurrence prefix.
  const shapes = new Map([
    [id + '.out', ['wire-J-out', {lead: opts.returnLead ?? .25, rfRaise: opts.returnRaise ?? 4,
      rfEndDrop: opts.returnDrop ?? .55, rfEndRamp: opts.returnRamp ?? .9}]],
    [X.id + '.0', ['wire-X-0', {lead: opts.branchLead ?? .49, rfShift: opts.shiftBranch ?? 0, rfShiftRadius: opts.shiftRadius ?? .135}]],
    [X.id + '.1', ['wire-X-1', {loop: opts.blindLead ?? .83, rfShift: opts.shiftBlind ?? 0, rfShiftRadius: opts.shiftRadius ?? .135}]],
    [Y.id + '.Lexit', ['wire-Y-Lexit', null]],
  ]);
  const boundary = component.id + '.';
  const links = component.wires.filter(w => !w.from.startsWith(boundary) && !w.to.startsWith(boundary)).map(({from,to}) => {
    const [name, shape] = shapes.get(from);
    const rail = name === component.id ? name + '-rail' : name;
    const start = all.get(from), end = all.get(to);
    return shape === null ? doglegToJoin(rail, from, to, start, end, elbow)
      : route(rail, from, to, start, end, {...opts, rf: true, ...shape});
  });
  const namespace=opts.namespace;
  const scope=link=>{
    if(!namespace)return link;
    const qualify=id=>namespace+'/'+id;
    const circuit=link.exp.circuit.remapPlacements(part=>scopePlacement(part,qualify(part.id)));
    return {...link,id:qualify(link.id),exp:describeParts(circuit)};
  };
  const ports={};
  for(const {from,to} of component.wires){
    if(from.startsWith(boundary))ports[from.slice(boundary.length)]=all.get(to);
    if(to.startsWith(boundary))ports[to.slice(boundary.length)]=all.get(from);
  }
  return {links:[...links.map(scope),join],join,ports,readPort:p('left')};
}
export async function buildRF(word, opts = {}) {
  return rfComponent(word).physics(opts);
}

// Reuse an RF occurrence inside a parent-owned physical world. Placement
// neither advances time nor admits a marble. Boundary coordinates originate
// in the actual mounted children and aliases, never the semantic labels.
export async function placeRF(n, world, opts = {}) {
  opts={...RF_PROFILE,...opts};
  const origin=opts.origin??[0,0,0];
  if(!Array.isArray(origin)||origin.length!==3||!origin.every(Number.isFinite))throw Error('Invalid origin');
  const rooms=[];
  for(const [i,child] of n.children.filter(c=>c.probe?.digits).entries()){
    const pose=child.initialState().children[child.probe.digits[0][0]].value;
    rooms.push(await placeRoom(world,child.id,pose,add(origin,[i*(opts.spacing??1.45),(opts.baseY??0)+i*(opts.yOffset??0),0]),opts));
  }
  // Standalone historical RF uses its original receipt names. Nested occurrences
  // have independent scoped transport identifiers, without flattening their logical IDs.
  const {links,join,ports,readPort}=rfLinks(n,rooms,{...opts,namespace:opts.namespace??(n.id==='RF'?undefined:n.id)});
  const component=bindBoard(n,{rooms,links,join});
  const motors=links.map(({exp})=>mountRoute(world,exp,opts));
  const admissions={
    READ:offset=>({position:add(readPort,[offset,.0108,.001]),velocity:[0,0,opts.readSpeed??.20]}),
    FLIP:offset=>rooms[0].release('L',offset)
  };
  return {component,rooms,links,motors,ports,admissions};
}

export async function installRF(n, opts = {}) {
  opts={...RF_PROFILE,...opts};
  await initPhysics();const world=createWorld();
  try{
    const {component,rooms,links,motors,admissions}=await n.mountInto(world,opts);
    const monitor=machine(world,component,rooms,links,motors,{admissions,compare:(word,row,placed)=>compareTrace(word,row,placed,{core:w=>rfCore(w,n.id),inlets:['READ','FLIP']}),timeout:opts.timeout??800});
    opts.onInstall?.(world,monitor);
    return monitor;
  }catch(e){world.free();throw e;}
}
