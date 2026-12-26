import assert from 'node:assert/strict';
import {assemble,encodeProgram} from '../../assemblyc.mjs';
import {makeCPU,loadCPUImage} from '../../bit-cpu.mjs';

/** L4→L2/3: actual assembler and fixed hardware elaboration. Does not accept
 * MarbleC source, source AST, expected results, or source-level interpreter. */
export function compileMarblyToUMC(marbly,{strategy='shared-alu'}={}) {
  assert.equal(marbly.schema,'marbly-bit-isa/v1');
  const arch=marbly.architecture;
  const program=assemble(arch,marbly.assembly),rom=encodeProgram(arch,program);
  const hardware=makeCPU({...arch,strategy});
  const initial=loadCPUImage(hardware,rom,marbly.initialData);
  return Object.freeze({schema:'umc-sl/v1',strategy,hardware,
    wire:hardware.wire.slice(),entries:Object.freeze(hardware.entries.slice()),
    initial,entry:hardware.entries[0]});
}
