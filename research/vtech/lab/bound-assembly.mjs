// One assembly is the authority for BOTH semantic execution and geometry.
// Never accept a second view-specific placement, inferred wire or missing link.
import {Circuit} from '../../../src/circuit.js';
import {multiply,yawVector,yawRotation,add} from '../../../src/geometry/transforms.js';

const key=(id,port)=>id+'/'+port;
const copy=structuredClone;
const immutable=x=>{
 if (x && typeof x==='object') { Object.values(x).forEach(immutable); Object.freeze(x); }
 return x;
};
// Same declared display-only solids for placement screening and rendering.
export function modelHousingGeometry(circuit,i){
 return (i.component.physical(i.id).visuals??[]).map((v,n)=>{
  if(v.kind!=='motor-base')throw Error('Unsupported source display-only shape '+v.kind);
  return {id:i.id+'/display-'+n,displayOnly:true,shape:{kind:'box',size:v.size.map(x=>x*circuit.scale)},position:add(yawVector(v.position,i.yaw),i.position).map(x=>x*circuit.scale),rotation:multiply(yawRotation(i.yaw),v.rotation),color:'#e8bc28'};
 });
}
export class BoundAssembly {
 #circuit; #parts; #partIndex; #state; #cursor; #exits; #static;
 constructor(circuit,{entry,externalInputs=[],externalOutputs=[]}={}){
  if(!(circuit instanceof Circuit))throw Error('Requires the actual placed Circuit');
  this.#circuit=circuit;
  const ins=new Set(),outs=new Set(),allInputs=new Set(),allOutputs=new Set();
  const ports=new Map();
  for(const inst of circuit.instances){
   if(!inst.component.physicalSupported)throw Error('Unqualified model primitive: '+inst.id);
   for(const [name,port] of Object.entries(inst.component.ports)){
    const k=key(inst.id,name),frame=circuit.port(inst.id,name);
    ports.set(k,frame);
    (port.direction==='input'?allInputs:allOutputs).add(k);
   }
  }
  for(const {from,to} of circuit.connections){
   const a=key(from.component,from.port),b=key(to.component,to.port);
   if(outs.has(a)||ins.has(b))throw Error('Fan-out or fan-in requires an explicit part: '+a+' → '+b);
   outs.add(a);ins.add(b);
  }
  const audit=(all,joined,declared,direction)=>{
   const boundary=new Set(declared.map(p=>key(p.component,p.port)));
   if(boundary.size!==declared.length)throw Error('Duplicate boundary '+direction);
   for(const k of boundary)if(!all.has(k)||joined.has(k))throw Error('Invalid boundary '+k);
   for(const k of all)if(!joined.has(k)&&!boundary.has(k))throw Error('Unconnected '+direction+' '+k);
   return boundary;
  };
  audit(allInputs,ins,externalInputs,'inlet');
  this.#exits=audit(allOutputs,outs,externalOutputs,'outlet');
  if(!entry||!allInputs.has(key(entry.component,entry.port)))throw Error('Invalid start inlet');
  // No unrelated disconnected component islands. Ports and all geometry are
  // obtained using the exact same Circuit instance; no renderer can reposition.
  const neighbors=new Map(circuit.instances.map(i=>[i.id,[]]));
  for(const {from,to} of circuit.connections){neighbors.get(from.component).push(to.component);neighbors.get(to.component).push(from.component);}
  const seen=new Set([entry.component]),work=[entry.component];
  for(let i=0;i<work.length;i++)for(const n of neighbors.get(work[i]))if(!seen.has(n)){seen.add(n);work.push(n);}
  if(seen.size!==circuit.instances.length)throw Error('Disconnected assembly instances');
  const bodies=circuit.bodies(),visuals=circuit.visuals();
  this.#parts=circuit.instances.map((i,index)=>{
   const own=b=>b.id===i.id||b.id.startsWith(i.id+'/');
   const geometry=bodies.filter(own);
   // Explicit manufacturer-inspired visual housing from the SAME component
   // recipe; not a collider or support certification. It is included in
   // both views only, and carries its actual owner and transform.
   const visualGeometry=modelHousingGeometry(circuit,i);
   if(!geometry.length)throw Error('Missing model geometry: '+i.id);
   return immutable({id:i.id,index,name:i.component.name,position:[...i.position],yaw:i.yaw,evidence:copy(i.component.evidence),
    ports:Object.fromEntries(Object.keys(i.component.ports).map(p=>[p,copy(ports.get(key(i.id,p)))])),
    geometry:copy(geometry),visualGeometry:copy(visualGeometry),elevation:i.component.elevation});
  });
  if(this.#parts.reduce((n,p)=>n+p.geometry.length,0)!==bodies.length)throw Error('Nonunique/missing body owner');
  this.#partIndex=new Map(this.#parts.map(p=>[p.id,p]));
  this.#static=immutable({parts:this.#parts,wires:copy(circuit.connections),visuals:copy(visuals),
   entry:copy(entry),externalInputs:copy(externalInputs),externalOutputs:copy(externalOutputs),
   qualification:'exact modeled port mates; continuous geometry, support, swept clearance and stock fit not certified'});
  this.#state=new Map(circuit.instances.map(i=>[i.id,circuit.initialState(i.id)]));
  this.#cursor={component:entry.component,port:entry.port};
 }
 get manifest(){return this.#static;}
 get cursor(){return copy(this.#cursor);}
 stateOf(id){if(!this.#state.has(id))throw Error('Unknown state owner ' +id);return copy(this.#state.get(id));}
 get state(){return Object.fromEntries([...this.#state].map(([id,s])=>[id,copy(s)]));}
 // Both renderers consume these scene records. The only mutable pose is
 // explicitly declared by that same component's stateVisual metadata.
 scenePart(id){
  const p=this.#partIndex.get(id);if(!p)throw Error('Unknown scene part '+id);
  return {...p,state:copy(this.#state.get(p.id)),geometry:[...p.geometry,...p.visualGeometry].map(b=>{
   if(!b.stateVisual)return b;
   const {axis,angles}=b.stateVisual,a=angles[this.#state.get(p.id)];
   if(!Number.isFinite(a))throw Error('No model pose for semantic state '+p.id);
   const q=[...axis.map(v=>v*Math.sin(a/2)),Math.cos(a/2)];
   return {...b,rotation:multiply(b.rotation,q)};
  })};
 }
 scene(){return this.#parts.map(p=>this.scenePart(p.id));}
 // The only operation that advances control is the Component transition
 // followed by Circuit.next. It cannot jump to a coordinate or omit tracks.
 // Preview uses the identical deterministic local transition but never
 // mutates the retained state or cursor. This supports an in-flight display.
 peek(){
  if(!this.#cursor)throw Error('Assembly has stopped');
  const {component,port}=this.#cursor,c=this.#circuit,old=copy(this.#state.get(component));
  const r=c.pass(component,{id:'control'},port,old),next=c.next(component,r.output);
  if(!next&&!this.#exits.has(key(component,r.output)))throw Error('Unexpected missing wire');
  return immutable({component,input:port,output:r.output,before:old,after:copy(Object.hasOwn(r,'state')?r.state:old),next:copy(next),
   entryFrame:c.port(component,port),exitFrame:c.port(component,r.output),duration:r.duration,halted:!next});
 }
 step(){
  const event=this.peek();
  this.#state.set(event.component,copy(event.after));
  this.#cursor=event.next?copy(event.next):null;
  return event;
 }
}
