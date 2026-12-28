// Versioned teaching-only compiler adapter. It emits the same textual
// Marbly artifact as the frozen course adapter. No UMC or VTech dependency.
import {emitMarbly} from '../../papers/umc-course/engine/marblec-forward.mjs';
export function compileForwardMarbleCToMarbly(source, architecture) {
  const e = emitMarbly(source, architecture);
  return Object.freeze({
    schema: 'marbly-bit-isa/v1',
    architecture: Object.freeze({...architecture}),
    assembly: e.assembly,
    initialData: e.initialData,
    variables: e.variables,
    wordCount: e.words,
    origins: e.origins,
  });
}
