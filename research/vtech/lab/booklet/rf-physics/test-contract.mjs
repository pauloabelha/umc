import assert from 'node:assert/strict';
import {rfComponent,rfCore,buildRF} from './board.mjs';
import {checkInventory} from '../connected/contract.mjs';
const read=state=>['X','Y'].map(id=>state.children[id].children[id+'/D'].value).join('');
let cases=0;
for(let w=0;w<4;w++){
 const rig=await buildRF(w);try{
  checkInventory(rig);
  let a=rfComponent(w).session(),b=rig.component.session(),c=rfCore(w).session();
  for(const [i,inlet] of ['READ','READ','FLIP','FLIP','READ','FLIP'].entries()){
   const request={[inlet]:[{id:'C-'+i,material:'C'}]};
   const out=[a,b,c].map(s=>s.run(request,{limit:4096}));
   assert(out.every(r=>r.ready));
   assert.deepEqual(out[0].outputs,out[1].outputs);
   assert.deepEqual(out[0].outputs,out[2].outputs);
   assert.equal(read(a.state),read(b.state));assert.equal(read(a.state),read(c.state));cases++;
  }
 }finally{rig.dispose();}
}
console.log('RF direct, installed semantic and observation core agree:',cases,'retained calls');
