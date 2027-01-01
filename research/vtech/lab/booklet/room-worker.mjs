import {openBench} from './room-installation.mjs';

// Back pressure from the reader limits the worker to one outstanding batch.
// The solver alone moves the spheres. A frame contains observations only.
let bench;
self.onmessage = async ({
  data: {input, layout, semantic, ports, request, id, prepare, inlet, count = 0},
}) => {
  try {
    let parts;
    if (input !== undefined) {
      bench?.dispose();
      bench = undefined;
      bench = await openBench(input, layout, semantic, ports, request, id);
      parts = bench.parts;
    }
    if (!bench) throw Error('Worker needs a component');
    if (prepare) bench.prepare();
    else if (inlet !== undefined) bench.send(inlet);
    const {rig} = bench;
    for (let i = 0; i < count && rig.status === 'running'; i++) rig.step();
    const {tick, status, history, events} = rig;
    const allowed = bench.allowed();
    let phase = 'failed';
    if (status === 'running') phase = 'running';
    else if (bench.canPrepare()) phase = 'prepare';
    else if (allowed.length) phase = 'ready';
    self.postMessage({
      parts,
      phase,
      allowed,
      tick,
      status,
      view: bench.observe(),
      events,
      latest: history.at(-1),
      completed: history.filter((h) => h.status === 'pass').length,
    });
  } catch (err) {
    self.postMessage({error: err.message});
  }
};
