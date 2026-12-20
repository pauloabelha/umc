import assert from 'node:assert/strict';
import fs from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {makeExperiment} from './src/simulator/catalog.js';

const root = process.argv[2];
const bench = root + '/research/shared-toggle/';
const rows = [];
for (const dx of ['-.001','0','.001']) {
  for (const vz of ['0','.05','.10']) {
    const path = bench + `two-port-tolerance-next/trial-${dx}-${vz}.json.gz`;
    const run = JSON.parse(gunzipSync(fs.readFileSync(path)));
    const reads = run.rows.filter(row => !row.isBlind);
    assert.equal(reads.length, 40);
    assert(reads.every(row => row.pass));
    rows.push({dxMm: 1000*Number(dx), vzMps: Number(vz), passing: reads.length});
  }
}

const {circuit, marble} = makeExperiment({component:'t-gate',initialState:'left'});
const [x,y,z] = marble.position, r = marble.radius, g = 9.81;
const bodies = circuit.bodies();
const floor = bodies.find(b=>b.id === 'gate/in-floor');
const [qx,qy,qz,qw] = floor.rotation;
assert(qy === 0 && qz === 0);
const ny = 1 - 2*qx*qx, nz = 2*qx*qw;
const support = floor.position[1] + (floor.shape.size[1]/2+r-nz*(z-floor.position[2]))/ny;
const contactY = support-r*ny, contactZ = z-r*nz;
assert(Math.abs(-nz*(contactY-floor.position[1])+ny*(contactZ-floor.position[2])) < floor.shape.size[2]/2);

function wall(side) {
  const b = bodies.find(b => b.id===`gate/in-wall-${side}`);
  const [wx,wy,wz,ww] = b.rotation;
  assert(wx===0 && wz===0);
  const nx = 1-2*wy*wy, nz = -2*wy*ww;
  const faceX = b.position[0] + (-side*b.shape.size[0]/2-nz*(z-b.position[2]))/nx;
  return [faceX, faceX-side*r/nx];
}
const [faceLeft, centerLeft] = wall(-1);
const [faceRight, centerRight] = wall(1);
assert(centerLeft < x-.001 && centerRight > x+.001);
const pin = JSON.parse(fs.readFileSync(bench + 'direct-return/receipt.json'));
const portY = pin.blind.y+.2;
const launchDrop = portY-y;
const deckHead = portY-support;
assert(launchDrop > 0 && deckHead > launchDrop);
const maxStagedKineticHead = .10**2/(2*g);
const ballisticVy = Math.sqrt(2*g*launchDrop);
console.log(JSON.stringify({rows,stagedPositionMm: marble.position.map(v=>1000*v),
 wallFacesAtStageZMm:[faceLeft,faceRight].map(v=>1000*v),
 erodedWallPlanesAtStageZMm:[centerLeft,centerRight].map(v=>1000*v),
 deckTangentCenterAtStageZMm:1000*support, launchAboveTangentMm:1000*(y-support),
 portYmm:1000*portY, headToStagedCenterMm:1000*launchDrop,
 headToSupportedCenterMm:1000*deckHead,
 maxStagedTranslationHeadMm:1000*maxStagedKineticHead,
 headToStagedCenterAfterReservingMaxStagedSpeedMm:1000*(launchDrop-maxStagedKineticHead),
 ballisticDownwardSpeedAtStagedCenterMps:ballisticVy},null,2));
