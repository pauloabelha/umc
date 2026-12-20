// This adapter only constructs the four rotor descriptors once per independent run.
// Neither motor rates nor the simulation clock are changed.
import {drivePose} from '../../../src/geometry/transforms.js';

const rotorIds=['lift/rotor','lift2/rotor','lift3/rotor','lift4/rotor'];
export function fixedPhaseWorld(physicalWorld,seconds){
  if(seconds.length!==4||!seconds.every(n=>Number.isFinite(n)&&n>=0&&n<1))
    throw Error('Expected four virtual ages within the first pocket pitch');
  return (circuit,options)=>{
    const original=circuit.bodies(), found=original.filter(body=>body.drive).map(body=>body.id);
    if(found.join(' ')!==rotorIds.join(' '))throw Error('Unexpected powered body ordering');
    if(seconds.every(n=>n===0))return physicalWorld(circuit,options);
    const bodies=original.map(body=>{
      const i=rotorIds.indexOf(body.id); if(i<0||seconds[i]===0)return body;
      if(body.drive.kind!=='rotation'||body.drive.angularSpeed!==-2*Math.PI/8||
          body.rotation.some((x,j)=>x!==body.drive.rotation[j]))
        throw Error('Unexpected rotor speed, pose or drive kind');
      // Advance angle consistently in both the initial collider frame and the
      // continuously advancing drive frame. No one-tick startup impulse.
      const {rotation}=drivePose(body.drive,seconds[i]);
      return {...body,rotation,drive:{...body.drive,rotation}};
    });
    return physicalWorld({physicalSupported:circuit.physicalSupported,scale:circuit.scale,bodies:()=>bodies},options);
  };
}
