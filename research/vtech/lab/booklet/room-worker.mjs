import {buildBoard} from './connected/board.mjs';
import {buildRF} from './rf-physics/board.mjs';
import {boardParts, boardView} from './connected/display.mjs';
import {createRoomSemantics} from './shared-physics/semantic.mjs';
import {installedComponent, installRoom} from './room-installation.mjs';

function roomParts(model) {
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
  return {board, geometry, display, radius, transforms, returnExp, routes};
}

// Back pressure from the reader limits the worker to one outstanding batch.
// The solver alone moves the spheres. A frame contains observations only.
let rig, inputs, requestType, observe;
self.onmessage = async ({
  data: {input: bit, layout, semantic, ports, request, prepare, inlet, count = 0},
}) => {
  try {
    let parts;
    if (bit !== undefined) {
      inputs = ports;
      requestType = request;
      if (layout === 'connected' || layout==='rf-connected') {
        rig = layout==='rf-connected' ? await buildRF(bit) : await buildBoard(bit, {semantic});
        parts = boardParts(rig);
        observe = () => boardView(rig);
      } else {
        const model = await installRoom(bit, layout);
        rig = semantic ? createRoomSemantics(model, bit, installedComponent(bit, model)) : model;
        parts = roomParts(model);
        if (semantic) model.dispose();
        observe = () => rig.snapshot();
      }
    }
    // The setup mouth is private. A public operation always enters a
    // declared port, and can only be sent once the resident is held.
    if (prepare) rig.drop('B', 'helper');
    else if (inlet !== undefined) {
      if (!inputs.includes(inlet)) throw Error('Unknown inlet ' + inlet);
      rig.drop(requestType, inlet);
    }
    for (let i = 0; i < count && rig.status === 'running'; i++) rig.step();
    const {tick, status, history, events} = rig;
    const allowed = inputs.filter((port) => rig.canDrop(requestType, port));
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
      view: observe(),
      events,
      latest: history.at(-1),
      completed: history.filter((h) => h.status === 'pass').length,
    });
  } catch (err) {
    self.postMessage({error: err.message});
  }
};
