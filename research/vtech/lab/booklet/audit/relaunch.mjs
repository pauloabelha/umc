// One admission after HALT runs the same program body on retained variables.
// Declarations load an image just once. No data, helper or counter is written.
import {HALT} from '../../../papers/umc-course/engine/bit-cpu.mjs';
import {equalBits} from '../../../papers/umc-course/engine/one-barrel-net.mjs';
import {runMarbly} from '../../../papers/umc-course/engine/vertical-slices/engines/marbly.mjs';
import {evaluate} from '../reader-source.mjs';

export function relaunch(previous, cpu, net, entry) {
  if (cpu.cursor !== HALT || net.cursor !== HALT || entry !== cpu.cpu.entries[0])
    throw Error('Relaunch requires HALT and the original program entry');
  net.balance();
  if (!equalBits(cpu.bits,net.bits)) throw Error('Relaunch store disagreement');

  const retained = evaluate(previous.source,null,previous.retained);
  const pack = values => Object.entries(previous.variables)
    .reduce((data,[name,v]) => data + values[name] * 2**v.offset,0);
  const m = {...previous,retained,initialData:pack(retained)};
  if (m.initialData !== cpu.observe().data) throw Error('Relaunch source mismatch');
  const reference = runMarbly(m);
  const expectedResult = pack(evaluate(m.source,null,retained));
  if (reference.final.data !== expectedResult) throw Error('Relaunch ISA mismatch');

  net.externalLaunch(entry);
  cpu.cursor = entry;
  return {m,reference,observed:cpu.observe(),expectedResult};
}
