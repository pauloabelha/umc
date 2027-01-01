import assert from 'node:assert/strict';
import {checkInventory} from '../connected/contract.mjs';
import {screen} from '../connected/geometry.mjs';
import {clearance} from '../loop/clearance.mjs';
import {buildRF,RF_PROFILE} from './board.mjs';
for(let word=0;word<4;word++){
  const result=await screen(word,{},buildRF);
  const rig=await buildRF(word);checkInventory(rig);
  const parts=rig.links.flatMap(l=>l.exp.parts),connections=rig.links.flatMap(l=>l.exp.connections);
  const designHits=clearance({bodies:rig.links.flatMap(l=>l.exp.bodies),connections});
  assert.equal(result.hits.filter(h=>!h.adjacent).length,0,'nonadjacent collision');
  assert.equal(designHits.length,0,'source-coordinate inter-route collision');
  console.log(JSON.stringify({word,profile:RF_PROFILE,parts:parts.length,powered:parts.filter(p=>p.kind==='FerryElevator').length,designHits,...result}));
  rig.dispose();
}
