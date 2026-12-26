import {emitMarbly} from '../../marblec.mjs';

/** L5→L4: textual bit-ISA Marbly only. No ROM or hardware object. */
export function compileMarbleCToMarbly(source,architecture) {
  const emitted=emitMarbly(source,architecture);
  return Object.freeze({schema:'marbly-bit-isa/v1',
    architecture:Object.freeze({...architecture}),assembly:emitted.assembly,
    initialData:emitted.initialData,variables:emitted.variables,
    wordCount:emitted.words,origins:emitted.origins});
}
