// Compose actual transport definitions using their socket frames. The route
// owns no special-case component names, dimensions, state, or physics.
import {Circuit} from '../../../../../src/circuit.js';
import {assertFrame,validateFrames} from '../../../../../src/socket.js';
import {add,yawVector} from '../../../../../src/geometry/transforms.js';

export function frameRoute(id, source, target, parts) {
  assertFrame(source,'output');
  assertFrame(target,'input');
  if (!parts.length) throw Error('Empty route');
  const instances=[], connections=[];
  let previous=source;
  for(const [i,component] of parts.entries()){
    const inlet=assertFrame(component.ports.in,'input');
    assertFrame(component.ports.out,'output');
    // A planar route cannot silently rotate a vertical or tilted frame.
    const yaw=Math.atan2(previous.normal[2],-previous.normal[0])-
      Math.atan2(-inlet.normal[2],inlet.normal[0]);
    // Yaw rotates +X toward -Z; align the inlet outward with -previous.
    const position=add(previous.position,yawVector(inlet.position,yaw).map(v=>-v));
    const instance=component.instantiate(id+'-'+i,{position,yaw});
    instances.push(instance);
    const at=port=>({...port,position:add(position,yawVector(port.position,yaw)),
      normal:yawVector(port.normal,yaw),up:yawVector(port.up,yaw)});
    validateFrames(previous,at(inlet));
    if(i) connections.push({from:{component:instances[i-1].id,port:'out'},to:{component:instance.id,port:'in'}});
    previous=at(component.ports.out);
  }
  validateFrames(previous,target);
  return new Circuit(instances,{connections});
}
