// Nominal model calibration coupon. Use the existing physical catalog,
// actual physical backend and observer. Do not infer a stock contract.
import {physicalWorld} from '../../../../src/backends/physical.js';
import {makeExperiment} from '../../../../src/simulator/catalog.js';
const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
for(const component of ['straight-track','curve-track','ramp','ferry']){
 for(const speed of [.15,.4,.8])for(const offset of [-.005,0,.005])for(const rolling of [false,true]){
  const experiment=makeExperiment({component}),{circuit,instance,marble,observe}=experiment;
  const port=circuit.port(instance.id,'in');
  const velocity=port.normal.map(v=>-v*speed),side=cross(port.up,port.normal);
  const position=marble.position.map((v,i)=>v+side[i]*offset);
  const spin=rolling?cross(port.up,velocity).map(x=>x/marble.radius):[0,0,0];
  const world=await physicalWorld(circuit,{timestep:1/960});
  try{
   world.addMarble({...marble,position,velocity,spin});
   const input=world.snapshot(marble.id,{includeSpin:true});
   let prev=input,result,current=input;
   for(let tick=0;tick<20*960;tick++){
    world.step();current=world.snapshot(marble.id,{includeSpin:true});
    result=observe(prev,current);
    if(result)break;
    prev=current;
   }
   console.log(JSON.stringify({component,speed,offset,rolling,initialFixture:'catalog',input,output:current,status:result?.status??'timeout',port:result?.output??null}));
  }finally{world.dispose()}
 }
}
