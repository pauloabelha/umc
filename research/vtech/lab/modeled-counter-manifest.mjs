// Extract an ACTUAL existing port-mated modeled Circuit, not an invented
// layout. No physics solver is constructed. This is the positive static
// reference for a later common renderer. Stock fit remains unqualified.
import {makeCounterFixture} from './counter-fixture.mjs';
const equal=(a,b,sign=1)=>a.every((x,i)=>Math.abs(x-sign*b[i])<1e-9);
export function modeledCounterManifest(initial=0,cut='intact'){
 const {circuit}=makeCounterFixture(initial,cut),ids=new Set(circuit.instances.map(p=>p.id)),bodies=circuit.bodies(),visuals=circuit.visuals(),wires=[];
 for(const {from,to} of circuit.connections){
  const a=circuit.port(from.component,from.port),b=circuit.port(to.component,to.port);
  if(!ids.has(from.component)||!ids.has(to.component)||a.direction!=='output'||b.direction!=='input'||!equal(a.position,b.position)||!equal(a.normal,b.normal,-1)||!equal(a.up,b.up))throw Error('Non-mating modeled ports');
  wires.push({from,to,frame:a});
 }
 // Associate actual transformed bodies with their source Component ID.
 const components=circuit.instances.map(p=>({id:p.id,name:p.component.name,ports:Object.fromEntries(Object.keys(p.component.ports).map(k=>[k,circuit.port(p.id,k)])),geometry:bodies.filter(b=>b.id===p.id||b.id.startsWith(p.id+'/')),elevation:p.component.elevation}));
 if(components.reduce((s,p)=>s+p.geometry.length,0)!==bodies.length)throw Error('Body identity loss');
 return {components,wires,bodies,visuals,modeledPhysicalSupported:circuit.physicalSupported,stockFit:false,cut};
}
