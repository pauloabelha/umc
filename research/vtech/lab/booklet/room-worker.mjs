import {createRoomSemantics} from './shared-physics/semantic.mjs';
import {installedComponent, installRoom} from './room-installation.mjs';

// Back pressure from the reader limits the worker to one outstanding batch.
// The solver alone moves the spheres. A frame contains observations only.
let rig, inputs;
self.onmessage = async ({data: {input: bit, layout, semantic, ports, prepare, inlet, count = 0}}) => {
  try {
    let parts;
    if (bit !== undefined) {
      inputs = ports;
      const model = await installRoom(bit, layout);
      rig = semantic ? createRoomSemantics(model, bit, installedComponent(bit, model)) : model;
      const {board, geometry, display, radius, transforms, returnExp} = model;
      const routes = model.routes.map(({port, join, exp}) => {
        const parts = exp.parts.map(({id, kind}) => ({id, kind}));
        if (!join) return {port, parts};
        // The passive guide belongs to the return it feeds. Its two
        // presenting outlets come from the installed wiring.
        const sources = model.topology.routes
          .filter(({to}) => to.startsWith(join.id + '.'))
          .map(({from}) => from);
        return {port, sources, parts: [{id: join.id, kind: join.component.name}, ...parts]};
      });
      parts = {board, geometry, display, radius, transforms, returnExp, routes};
      if (semantic) model.dispose();
    }
    // The setup mouth is private. A public operation always enters a
    // declared port, and can only be sent once the resident is held.
    if (prepare) rig.drop('B', 'helper');
    else if (inlet !== undefined) {
      if (!inputs.includes(inlet)) throw Error('Unknown inlet ' + inlet);
      rig.drop('C', inlet);
    }
    for (let i = 0; i < count && rig.status === 'running'; i++) rig.step();
    const {tick, status, history, events} = rig;
    const allowed = inputs.filter((port) => rig.canDrop('C', port));
    let phase = 'failed';
    if (status === 'running') phase = 'running';
    else if (rig.canDrop('B', 'helper')) phase = 'prepare';
    else if (allowed.length) phase = 'ready';
    self.postMessage({
      parts,
      phase,
      allowed,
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
