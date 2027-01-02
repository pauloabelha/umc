// One actual renamed RF component in a continuous world. Deliberately
// opt-in: the slow rigid-body path is separate from structural unit tests.
import assert from 'node:assert/strict';
import {rfComponent} from './board.mjs';
import {checkInventory} from '../connected/contract.mjs';
const node=rfComponent(1,'Nested');
const rig=await node.physics();
try {
  checkInventory(rig);
  const admission=node.admissions(rig);
  assert(admission.canPrepare());admission.prepare();
  function finish(status,exit){
    let ticks=0;while(rig.status==='running'&&ticks++<768004)rig.step();
    const row=rig.history.at(-1);
    assert.equal(rig.status,status);
    if(exit!==undefined)assert.equal(row.exit,exit);
    console.log(JSON.stringify({tick:rig.tick,status:rig.status,row}));
  }
  finish('waiting');
  admission.send('READ','C');finish('pass','R1');
  admission.send('FLIP','C');finish('pass','Done');
}finally{rig.dispose()}
