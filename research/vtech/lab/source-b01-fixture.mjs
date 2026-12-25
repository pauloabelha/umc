// Source-informed finite structural modules. The dimensions are hypotheses
// on the existing .06m model grid; they are NOT measured stock dimensions.
// The top B01 is a traversed part, not invisible support geometry.
// Source: Ultimate XL100E build guide PDF p3 step 1-2: alternating B01
// and T06 rails, with feet seated on P01. This fixture is a small witness
// of that assembly grammar, not the complete illustrated machine.
import {Component} from '../../../src/component.js';
import {Circuit} from '../../../src/circuit.js';
import {straightTrack} from '../../../src/components/straight-track.js';
import {BoundAssembly} from './bound-assembly.mjs';
import {auditStockConnections,sourceEvidence} from './stock-connector-contract.mjs';
const U=.06,eps=1e-10;
const box=(id,position,size,color)=>({id,position,rotation:[0,0,0,1],shape:{kind:'box',size},motion:'fixed',color,friction:.2,restitution:0});
const equal=(a,b)=>a.every((x,i)=>Math.abs(x-b[i])<eps);
export function b01Model(){
 const ports={in:{direction:'input',position:[0,0,0],normal:[-1,0,0],up:[0,1,0]},out:{direction:'output',position:[U,0,0],normal:[1,0,0],up:[0,1,0]}};
 return new Component({name:'B01 Straight support — model',ports,expectedDuration:1,
 evidence:{source:sourceEvidence.XL100,status:'source-informed-unmeasured',scope:'Blue B01 with traversable upper channel, four feet and lower mating datum; dimensions estimated.',mount:{bottom:[U/2,-U,0]},path:[[0,0,0],[U,0,0]]},
 semantic({input,marble}){if(input!=='in'||!marble?.id)throw Error('B01 requires identified marble');return {output:'out',marble:structuredClone(marble)};},
 physical(id){
  const c='#149bd4',bodies=[box(id+'/channel-floor',[U/2,-.004,0],[U,.008,.058],c)];
  for(const z of [-.027,.027]){bodies.push(box(id+'/upper-wall-'+z,[U/2,.009,z],[U,.026,.005],c),box(id+'/side-skirt-'+z,[U/2,-.019,z],[U,.026,.005],c));
   for(const x of [.008,U-.008])bodies.push(box(id+'/foot-'+x+'-'+z,[x,-.046,z],[.012,.028,.009],c));}
  return {bodies};
 }});
}
export function p01Model(id,origin){
 const c='#e8e7df',g=[],seats=[];
 // Four-by-two open frames. Actual stock underside tab shape not measured.
 for(let x=0;x<4;x++)for(let z=0;z<2;z++){
  const p=[origin[0]+(x+.5)*U,origin[1],origin[2]+(z+.5)*U];seats.push({id:id+'/'+x+'/'+z,position:p});
  for(const dz of [-.027,.027])g.push(box(id+'/edge-x-'+x+'-'+z+'-'+dz,[p[0],p[1]-.003,p[2]+dz],[.06,.006,.006],c));
  for(const dx of [-.027,.027])g.push(box(id+'/edge-z-'+x+'-'+z+'-'+dx,[p[0]+dx,p[1]-.003,p[2]],[.006,.006,.048],c));
 }
 return {id,name:'P01 Base plate — model',position:origin,yaw:0,geometry:g,seats,evidence:{source:sourceEvidence.XL100,status:'source-informed-unmeasured',scope:'Four-by-two open grid from stock illustration; interlocking tabs and dimensions unmeasured.'}};
}
export function validateBaseMates(plates,joins){
 const ids=new Map(plates.map(p=>[p.id,p])),neighbors=new Map(plates.map(p=>[p.id,[]])),edges=new Set();
 for(const {left,right} of joins){
  const a=ids.get(left),b=ids.get(right);if(!a||!b||left===right||edges.has(left+'/'+right))throw Error('Invalid base mate');
  if(!equal([a.position[0]+4*U,a.position[1],a.position[2]],b.position))throw Error('Base edge does not mate');
  edges.add(left+'/'+right);neighbors.get(left).push(right);neighbors.get(right).push(left);
 }
 const visited=new Set([plates[0].id]),queue=[plates[0].id];
 for(let i=0;i<queue.length;i++)for(const n of neighbors.get(queue[i]))if(!visited.has(n)){visited.add(n);queue.push(n);}
 if(visited.size!==plates.length)throw Error('Disconnected base plates');
 return {modelBaseMates:joins.length,stockFitCertified:false};
}
export function validateStructuralMounts(parts,plates,mates){
 const byId=new Map(parts.map(p=>[p.id,p])),seats=new Map(plates.flatMap(p=>p.seats.map(s=>[s.id,s]))),usedPart=new Set(),usedSeat=new Set();
 for(const m of mates){
  const p=byId.get(m.part),s=seats.get(m.seat);
  if(!p||!s||!p.evidence.mount||usedPart.has(m.part)||usedSeat.has(m.seat))throw Error('Invalid or duplicate structural mate');
  // This fixture uses only unrotated B01; do not silently accept other yaw.
  if(Math.abs(p.yaw)>eps)throw Error('Unsupported structural yaw');
  const bottom=p.position.map((x,i)=>x+p.evidence.mount.bottom[i]);
  if(!equal(bottom,s.position))throw Error('Structural seat does not mate '+m.part);
  usedPart.add(m.part);usedSeat.add(m.seat);
 }
 for(const p of parts)if(p.evidence.mount&&!usedPart.has(p.id))throw Error('Unseated structural block '+p.id);
 return {modelSeatMates:mates.length,stockFitCertified:false,loadCertified:false};
}
export function b01Fixture(){
 const defs=[b01Model(),straightTrack({length:U}),b01Model(),straightTrack({length:U}),b01Model()];
 const instances=defs.map((d,i)=>d.instantiate('leaf-'+i,{position:[i*U,U,U/2]}));
 const wires=instances.slice(1).map((p,i)=>({from:{component:instances[i].id,port:'out'},to:{component:p.id,port:'in'}}));
 const circuit=new Circuit(instances,{connections:wires});
 const assembly=new BoundAssembly(circuit,{entry:{component:'leaf-0',port:'in'},externalInputs:[{component:'leaf-0',port:'in'}],externalOutputs:[{component:'leaf-4',port:'out'}]});
 const plates=[p01Model('base0',[0,0,0]),p01Model('base1',[4*U,0,0])];
 const mates=[{part:'leaf-0',seat:'base0/0/0'},{part:'leaf-2',seat:'base0/2/0'},{part:'leaf-4',seat:'base1/0/0'}];
 const baseJoins=[{left:'base0',right:'base1'}],baseMates=validateBaseMates(plates,baseJoins);
 const mounts={...validateStructuralMounts(assembly.manifest.parts,plates,mates),...baseMates};
 return {assembly,plates,mates,baseJoins,mounts,stock:auditStockConnections(assembly.manifest),scene:()=>[...assembly.scene(),...plates]};
}
