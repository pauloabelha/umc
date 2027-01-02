import {compose} from '../../../../../src/assembly.js';

// A worker receives only data, including a recipe key, occurrence ID and initial value. The keys select
// local factories, never code or module URLs supplied by an incoming message.
// Keep the solver lazy so asking a component for its ports remains cheap.
function recipe(profile, input) {
  const {layout, note, install, mount} = profile;
  return {installation: Object.freeze({layout, input, note}), install, ...(mount&&{mount}), display};
}

async function display(node, host, {view, semantic = false, layout = node.installation.layout}) {
  if (view !== 'installation') throw Error('Unsupported component view: ' + view);
  const {roomBench} = await import('../room-bench.mjs');
  return roomBench(host, node.installation.input, semantic, layout, node);
}

export const connectedProfile = Object.freeze({
  layout: 'connected',
  note: 'Prepare places one B in each barrel. Run sends one C through the board.',
  caption: 'Track joins and lift clearances are experimental.',
  async restore(input) {
    return (await import('../connected/contract.mjs')).boardComponent(input);
  },
  async install(node, options) {
    return (await import('../connected/board.mjs')).installBoard(node, options);
  },
});

export const rfProfile = Object.freeze({
  layout: 'rf-connected',
  note: 'Experimental connected RF-bit. The Merge and return adapters do not yet match measured stock parts.',
  caption: 'Connected candidate: custom Merge and return adapters. Stock fit remains open.',
  async restore(input, id) {
    return (await import('../rf-physics/board.mjs')).rfComponent(input, id);
  },
  async install(node, options) {
    return (await import('../rf-physics/board.mjs')).installRF(node, options);
  },
  async mount(node, world, options) {
    return (await import('../rf-physics/board.mjs')).placeRF(node, world, options);
  },
  reading(word) {
    const x = word & 1, y = (word >> 1) & 1, poses = String(x) + y, digit = x ^ y;
    return {dataset: {poses, digit}, text: 'XY = ' + poses + ' · digit ' + digit};
  },
});

export const connectedInstallation = word => recipe(connectedProfile, word);
export const rfInstallation = (x, y) => recipe(rfProfile, x + 2 * y);

const layouts = Object.freeze({
  shared: {
    caption: 'Two custom Y guides share the lifts. Try Branch twice and Blind twice. A taller rim at X and a rebalanced barrel are experimental.',
    async build(bit, options) {
      return (await import('../joint-room/bank.mjs')).createSharedRoom(bit, options);
    },
  },
  compact: {
    caption: 'Three-level lifts and custom adapters. Check that B returns to the barrel after each Blind.',
    async build(bit, options) {
      return (await import('../compact-room/index.mjs')).createCompactRoom({...options, bit});
    },
  },
  reference: {
    caption: 'Experimental 40 mm extension at merge3. Repeated Blind can fail. Wait for B to return.',
    async build(bit, options) {
      return (await import('../shared-physics/room.mjs')).createPoweredRoomPhysics({...options, bit});
    },
  },
});

export function installRoom(bit, layout, options) {
  if (!Object.hasOwn(layouts, layout)) throw Error('Unknown shared bit installation ' + layout);
  return layouts[layout].build(bit, options);
}

async function installShared(node, {layout = node.installation.layout, ...options} = {}) {
  const {input} = node.installation;
  const {installedComponent} = await import('../room-installation.mjs');
  const rig = await installRoom(input, layout, options);
  try {
    const local = installedComponent(input, rig);
    // The existing hardware uses local stock IDs for colliders and markers.
    // Keep them in their own scope, even if a caller chooses e.g. D or B.
    rig.localComponent = local;
    rig.component = node.id === local.id ? local : compose({
      id: node.id, kind: node.kind, label: node.label, inputs: local.inputs, outputs: local.outputs,
      children: [local], probe: {...local.probe, readout: {parts: [local.id]}},
      inletLabels: local.inletLabels, lessonId: local.lessonId, source: local.source,
      state: local.state, transition: local.transition, limits: local.limits, geometry: local.geometry,
      wires: [
        ...local.inputs.map(p => ({from: node.id + '.' + p, to: local.id + '.' + p})),
        ...local.outputs.map(p => ({from: local.id + '.' + p, to: node.id + '.' + p})),
      ],
    });
    return rig;
  } catch (error) {
    rig.dispose();
    throw error;
  }
}

export const sharedProfiles = Object.freeze(Object.entries(layouts).map(([layout, {caption}]) =>
  Object.freeze({
    layout, caption, install: installShared,
    note: 'Blind uses the returns. Branch goes straight to D. Both retain the same B.',
    async restore(input, id = 'direct-shared') {
      if (input !== 0 && input !== 1) throw Error('Expected a rocker pose');
      return (await import('./room.mjs')).roomNode(id, input);
    },
  })));

const defaultRoom = sharedProfiles.find(p => p.layout === 'shared');
export const sharedInstallation = pose => recipe(defaultRoom, pose);
