// A read-only observer. No result from this module enters the lower engine.
import {evaluate} from './reader-source.mjs';

export function upperTraces(run) {
  if (!run.m) return {source: null, isa: null};
  const source = run.m.source ? [] : null;
  if (source) {
    const final = evaluate(run.m.source, (e) => source.push(e), run.m.retained);
    const encoded = Object.entries(run.m.variables).reduce(
      (word, [name, v]) => word + final[name] * 2 ** v.offset,
      0,
    );
    if (encoded !== run.reference.final.data)
      throw Error('Independent MarbleC / Marbly final-state mismatch');
  }
  const lines = new Map(run.m.assembly.split('\n').map((l) => [Number(l.match(/^I(\d+):/)[1]), l]));
  let pc = 0;
  const isa = [{instruction: 'Initial state', pc, data: run.m.initialData, halt: false}];
  for (const after of run.reference.steps) {
    isa.push({instruction: lines.get(pc), ...after});
    pc = after.pc;
  }
  return {source, isa};
}
export function decodedState(run, data) {
  return Object.fromEntries(
    Object.entries(run.m?.variables ?? {}).map(([name, v]) => [
      name,
      Math.floor(data / 2 ** v.offset) % 2 ** v.width,
    ]),
  );
}
