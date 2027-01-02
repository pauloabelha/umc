import {Circuit} from '../src/circuit.js';
import {describe} from '../research/vtech/lab/booklet/library/index.mjs';
import {simpleExperiment} from '../research/vtech/lab/booklet/loop/simple.mjs';
import {mergeBitLesson} from '../research/vtech/lab/booklet/library/merge-bit.mjs';
import {describeTransport} from '../research/vtech/lab/booklet/library/transport.mjs';

const source = 'src/simulator/catalog.js';
const descend=n=>[n,...n.children.flatMap(descend)];

// Project consecutive occurrences from the existing placed circuit. No
// dimensions, new pieces, motor settings or new socket positions are chosen.
export function sourcePath(circuit, ids, id){
  const byId=new Map(circuit.instances.map(p=>[p.id,p]));
  if(!ids.length||new Set(ids).size!==ids.length)throw Error('Expected distinct source occurrences');
  const parts=ids.map(key=>{
    const p=byId.get(key);
    if(!p||p.component.inputs.length!==1||p.component.outputs.length!==1)throw Error('Not a transport occurrence '+key);
    return p;
  });
  const connections=parts.slice(0,-1).map((p,i)=>{
    const q=parts[i+1];
    const c=circuit.connections.find(c=>c.from.component===p.id&&c.from.port===p.component.outputs[0]&&c.to.component===q.id&&c.to.port===q.component.inputs[0]);
    if(!c)throw Error('No source connection '+p.id+' → '+q.id);
    return c;
  });
  const first=parts[0],last=parts.at(-1);
  const segment=new Circuit(parts,{connections,scale:circuit.scale,speed:circuit.speed,cellSize:circuit.cellSize});
  return segment.contract({id,kind:'Transport (T)',source,entries:{in:first.id+'.'+first.component.inputs[0]},exits:{out:last.id+'.'+last.component.outputs[0]},
    state:'No retained logical data; the marble can be in transit.',
    transition:'Pass the same marble through the ordered child ports.',
    geometry:'Three consecutive occurrences of the Simple Loop candidate.',
    limits:'Candidate source geometry and nominal test sphere; stock fit, capture margins and repeated reliability remain open.',
    enrich:part=>describeTransport(part,source)});
}
const projections=new Map([mergeBitLesson].map(s=>[s.id,s]));
export const fixtureProjection=address=>projections.get(address.projection);
export function fixtureComponent(address,profile,experiment){
  if(!address)throw Error('Unknown Component address');
  const projected=fixtureProjection(address);
  if(projected){
    if(!profile||!address.profiles.includes(profile))throw Error('Unknown initial state');
    return projected.make(profile.id);
  }
  experiment??=simpleExperiment();
  if(address.profiles){
    if(!profile||!address.profiles.includes(profile))throw Error('Unknown transport profile');
    return sourcePath(experiment.circuit,profile.path,address.id);
  }
  const n=descend(describe(null,'simple-loop',experiment)).find(n=>n.id===address.id);
  if(!n)throw Error('Unknown source occurrence '+address.id);
  return n;
}
