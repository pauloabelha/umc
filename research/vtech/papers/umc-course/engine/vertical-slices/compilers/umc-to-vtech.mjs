import assert from 'node:assert/strict';
import {roomParts,elaborateRoom} from '../../room-topology.mjs';
import {hierarchicalVTechLayout} from '../../hierarchical-vtech-layout.mjs';
import {stockAssemblyGate} from '../../vtech-geom-gate.mjs';

/** L2→L1: stable dense room IDs and explicit wiring. It cannot read the
 * ISA, ROM mapping, operation names, source spec, or expected answer. */
export function compileUMCToVTech(umc) {
  assert.equal(umc.schema,'umc-sl/v1');
  assert.equal(umc.wire.length,3*umc.initial.length);
  assert.ok(umc.initial.every(x=>x===0||x===1));
  assert.ok(umc.wire.every(x=>x===-2||x===-3||(x>=0&&x<2*umc.initial.length)));
  assert.ok(umc.entries.includes(umc.entry));
  return Object.freeze({schema:'vtech-net/v1',wire:umc.wire.slice(),
    initial:umc.initial.slice(),entries:Object.freeze(umc.entries.slice()),entry:umc.entry,
    roomCount:umc.initial.length,roomParts,roomTemplate:elaborateRoom()});
}

/** L1→L0 is internal to VTech. The current backend exports a conditional
 * route embedding, not qualified stock meshes or an executable physical build. */
export function compileVTechGeometry(native) {
  assert.equal(native.schema,'vtech-net/v1');
  const layout=hierarchicalVTechLayout(native),gate=stockAssemblyGate(native);
  return {schema:'vtech-conditional-geometry/v1',layout,gate};
}
