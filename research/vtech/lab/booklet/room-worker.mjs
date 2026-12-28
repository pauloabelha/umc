import {createRoomSemantics} from './shared-physics/semantic.mjs';
import {createPoweredRoomPhysics} from './shared-physics/index.mjs';

// Back pressure from the reader limits the worker to one outstanding batch.
// The solver alone moves the spheres. A frame contains observations only.
let rig;
self.onmessage = async ({data: {bit, semantic, inlet, count = 0}}) => {
  try {
    let parts;
    if (bit !== undefined) {
      const model = await createPoweredRoomPhysics({bit});
      rig = semantic ? createRoomSemantics(model, bit) : model;
      const {board, geometry, display, radius, transforms, returnExp} = model;
      parts = {board, geometry, display, radius, transforms, returnExp};
      if (semantic) model.dispose();
    }
    if (inlet) rig.drop(inlet === 'helper' ? 'B' : 'C', inlet);
    for (let i = 0; i < count && rig.status === 'running'; i++) rig.step();
    const {tick, status, history, events} = rig;
    self.postMessage({
      parts,
      tick,
      status,
      view: rig.snapshot(),
      events,
      latest: history.at(-1),
      completed: history.filter((h) => h.status === 'pass').length,
    });
  } catch (err) {
    self.postMessage({error: err.message});
  }
};
