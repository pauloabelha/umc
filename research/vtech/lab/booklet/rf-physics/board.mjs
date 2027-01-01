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
import {bindBoard,junction,projectBoard} from '../connected/contract.mjs';
import {jointCore,swappedTopology} from '../joint-room/contract.mjs';
import {confluence} from '../joint-room/confluence.mjs';
import {describeParts} from '../m08/assembly.mjs';
import {path as route} from '../connected/links.mjs';
import {mountRoute} from '../returns/lift.mjs';
import {machine} from '../connected/board.mjs';
import {compareTrace} from '../connected/comparison.mjs';

export const RF_PROFILE=Object.freeze({joinZ:1.5,shiftRadius:.135,shiftBranch:1,shiftBlind:-1,branchLead:.49,blindLead:1.22,returnRaise:0,returnDrop:0,returnRamp:0});
export const rfComponent=word=>{if(!Number.isInteger(word)||word<0||word>3)throw Error('Expected two poses');return rfBit(word&1,(word>>1)&1);};
export function rfCore(word){
  const n=rfComponent(word);
  const children=n.children.map(child=>child.probe?.digits?jointCore(child.initialState().children[child.probe.digits[0][0]].value,swappedTopology,[],child.id):unplace(junction({id:child.id,exp:{circuit:new Circuit([confluence().instantiate(child.id)])}})));
  return projectBoard(n,{children});
}
function doglegToJoin(start,end,elbow){
  let at=start,yaw=-Math.PI/2,instances=[],connections=[];
  function put(name,component){
    const last=instances.at(-1),p=component.instantiate('wire-Y-Lexit-'+name,{position:at,yaw});instances.push(p);
    if(last)connections.push({from:{component:last.id,port:'out'},to:{component:p.id,port:'in'}});
    at=add(at,yawVector(component.ports.out.position,yaw));
  }
  put('bend1',curveTrack({radius:elbow,turn:-90}));yaw+=Math.PI/2;
  put('bend2',curveTrack({radius:elbow,turn:90}));yaw-=Math.PI/2;
  put('down',ramp({length:end[2]-at[2],drop:at[1]-end[1]}));
  if(Math.hypot(...at.map((x,i)=>x-end[i]))>1e-8)throw Error('Detached Y→J route '+at+' vs '+end);
  return {id:'wire-Y-Lexit',from:'Y.Lexit',to:'J.right',exp:describeParts(new Circuit(instances,{connections}))};
}
export function rfLinks(component,rooms,opts={}){
  const [X,Y]=rooms,elbow=opts.elbow??.137;
  const span=opts.joinSpan??.36;const z=opts.joinZ??4.2;const h=opts.joinHeight??-.35;
  const rightX=Y.ports.Lexit[0]+2*elbow;
  const def=confluence({span,length:opts.joinLength??.75,drop:.045,trim:false,reverse:true});
  const J=def.instantiate('J',{position:[rightX-span/2,h,z],yaw:-Math.PI/2});
  const circ=new Circuit([J]),join={id:'J',exp:describeParts(circ)};
  const p=name=>circ.port('J',name).position;
  const all=new Map([...Object.entries(X.ports).map(([k,v])=>['X.'+k,v]),...Object.entries(Y.ports).map(([k,v])=>['Y.'+k,v]),...['left','right','out'].map(k=>['J.'+k,p(k)])]);
  const links=component.wires.filter(w=>!w.from.startsWith(component.id+'.')&&!w.to.startsWith(component.id+'.')).map(({from,to})=>{
    if(from==='Y.Lexit')return doglegToJoin(all.get(from),all.get(to),elbow);
    return route('wire-'+from.replace('.','-'),from,to,all.get(from),all.get(to),{...opts,rf:true,...(from==='J.out'?{lead:opts.returnLead??.25,rfRaise:opts.returnRaise??4,rfEndDrop:opts.returnDrop??.55,rfEndRamp:opts.returnRamp??.9}:{}),...(from==='X.0'?{lead:opts.branchLead??.49,rfShift:opts.shiftBranch??0,rfShiftRadius:opts.shiftRadius??.135}:{}),...(from==='X.1'?{loop:opts.blindLead??.83,rfShift:opts.shiftBlind??0,rfShiftRadius:opts.shiftRadius??.135}:{})});
  });
  return {links:[...links,join],join,readPort:p('left')};
}
export async function buildRF(word, opts = {}) {
  return rfComponent(word).physics(opts);
}

export async function installRF(n, opts = {}) {
  opts={...RF_PROFILE,...opts};
  await initPhysics();const world=createWorld();
  try{
    const rooms=[];
    for(const [i,child] of n.children.filter(c=>c.probe?.digits).entries()){
      const pose=child.initialState().children[child.probe.digits[0][0]].value;
      rooms.push(await placeRoom(world,child.id,pose,[i*(opts.spacing??1.45),(opts.baseY??0)+i*(opts.yOffset??0),0],opts));
    }
    const {links,join,readPort}=rfLinks(n,rooms,opts);
    const component=bindBoard(n,{rooms,links,join});
    const motors=links.map(({exp})=>mountRoute(world,exp,opts));
    const admissions={
      READ:offset=>({position:add(readPort,[offset,.0108,.001]),velocity:[0,0,opts.readSpeed??.20]}),
      FLIP:offset=>rooms[0].release('L',offset)
    };
    const monitor=machine(world,component,rooms,links,motors,{admissions,compare:(word,row,placed)=>compareTrace(word,row,placed,{core:rfCore,inlets:['READ','FLIP']}),timeout:opts.timeout??800});
    opts.onInstall?.(world,monitor);
    return monitor;
  }catch(e){world.free();throw e;}
}
