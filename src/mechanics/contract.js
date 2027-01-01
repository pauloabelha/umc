import {compile} from '../topology.js';
import {describe} from '../reflection.js';
import {mechanicalComponent} from './provider.js';
import {composeNetwork} from './network.js';

export {marble, mechanicalComponent} from './provider.js';
export {composeNetwork} from './network.js';

// Both constructors retain the same binding tree. A parent can inline its
// children without sharing any state between runs or between occurrences.
const scopes = new WeakMap();
const group = () => ({children: new Map(), handoffs: new Map()});
const lookup = (root, path) => path.slice(1).reduce((g, id) => g.children.get(id), root);

function layout(plan, parts, handoffs) {
  const root = group();
  for (const [index, {path}] of plan.leaves.entries()) {
    let parent = root;
    for (const id of path.slice(1, -1)) {
      if (!parent.children.has(id)) parent.children.set(id, group());
      parent = parent.children.get(id);
    }
    parent.children.set(path.at(-1), {index, part: parts[index]});
  }
  plan.links.forEach(({wire, path}, i) => lookup(root, path).handoffs.set(wire, handoffs[i]));
  return root;
}

// Translate hierarchical snapshots only at the boundary of a run.
function unpack(group, snapshot, flat = {state: {}, readyAt: {}}) {
  for (const [name, child] of group.children) {
    if (!snapshot?.state || !Object.hasOwn(snapshot.state, name) || !Number.isFinite(snapshot.readyAt?.[name]))
      throw Error('Missing retained state or readiness: ' + name);
    if (child.children) unpack(child, snapshot.state[name], flat);
    else {
      flat.state[child.index] = snapshot.state[name];
      flat.readyAt[child.index] = snapshot.readyAt[name];
    }
  }
  return flat;
}

function pack(group, flat) {
  const state = {}, readyAt = {};
  for (const [name, child] of group.children) {
    if (child.children) {
      state[name] = pack(child, flat);
      readyAt[name] = Object.values(state[name].readyAt).reduce((t, next) => Math.max(t, next), 0);
    } else {
      state[name] = flat.state[child.index];
      readyAt[name] = flat.readyAt[child.index];
    }
  }
  return {state, readyAt};
}

function link(root, plan, parts, handoffs, options, providers) {
  const indexed = parts.map((binding, id) => {
    if (!binding || binding.definition !== plan.leaves[id].node)
      throw Error('No binding for ' + plan.leaves[id].path.join('/'));
    const {inlets, outlets} = binding;
    return {id, inlets, outlets, step: (s, e) => binding.step(s, {...e, component: binding.id})};
  });
  const routes = plan.links.map(({from, to}, i) => ({from, to, handoff: handoffs[i]}));
  const net = composeNetwork(indexed, routes, options);
  const scope = layout(plan, parts, handoffs);
  const aliases = parts.map(() => new Map());
  for (const [name, socket] of Object.entries(plan.outputs))
    aliases[socket.component].set(socket.port, name);

  function run(initial, arrivals = []) {
    const flat = unpack(scope, initial);
    flat.status = initial.status;
    if (initial.status === 'running') {
      flat.steps = initial.steps;
      flat.pending = initial.pending;
      flat.outputs = initial.outputs.map(e => ({...e, ...plan.outputs[e.port]}));
    }
    const inputs = arrivals.map(event => {
      if (!Object.hasOwn(plan.inputs, event.port)) throw Error('Unbound physical inlet');
      return {...event, ...plan.inputs[event.port]};
    });
    return net.run(flat, inputs).map(r => ({
      ...r, ...pack(scope, r),
      outputs: r.outputs.map(({component, port, ...emission}) => {
        const alias = aliases[component].get(port);
        if (!alias) throw Error('Unbound physical outlet');
        return {port: alias, ...emission};
      }),
    }));
  }
  const component = mechanicalComponent({
    definition: root,
    transition(snapshot, event) {
      const runs = run(snapshot, [event]);
      if (runs.some(r => r.status !== 'ready' && r.status !== 'failed'))
        throw Error('Incomplete mechanical relation: ' + runs.map(r => r.status).join(','));
      return runs.map(r => r.status === 'failed' ? r.failure : {
        state: {state: r.state, readyAt: r.readyAt}, readyAt: r.readyTime, outputs: r.outputs,
      });
    },
  });
  const bound = {...component, plan, run};
  if (providers) bound.initialState = () => pack(scope, {
    state: providers.map(p => p.initialState()), readyAt: providers.map(() => 0),
  });
  // Inlining an opaque root would inspect its children and discard its own
  // readiness boundary. Only expanded roots have a nested occurrence path.
  if (plan.leaves[0]?.path.length > 1) scopes.set(bound, scope);
  return Object.freeze(bound);
}

// A custom leaf resolver supplies its own physical assumptions. Without
// one, a component can publish a profile for the entire occurrence.
function declaredProfile(node) {
  const placement = node.placement ?? (node.component ? node : undefined);
  const transfer = node.transfer ?? placement?.component?.transfer;
  return transfer?.(describe(node), placement);
}

/** A model may cover an entire occurrence with profile(node, path).
 * Returning undefined delegates to the wiring or, at a leaf, model.leaf. */
export function compileMechanics(root, model = {}, options) {
  // The compiler retains each occurrence's exact path object. Saving the
  // choice here avoids a second lookup and distinguishes reused definitions.
  const profiles = model.profile || !model.leaf ? new Map() : undefined;
  const plan = profiles ? compile(root, {
    atomic(node, path) {
      let provider = model.profile?.(node, Object.freeze(path));
      if (provider === undefined && !model.leaf) provider = declaredProfile(node);
      if (provider === undefined) return false;
      profiles.set(path, provider);
      return true;
    },
  }) : compile(root);
  const providers = plan.leaves.map(({node, path}) => {
    const local = profiles?.has(path) ? profiles.get(path) : model.leaf?.(node, path);
    if (typeof local?.initialState !== 'function' || typeof local.transition !== 'function')
      throw Error('Missing mechanical profile: ' + path.join('/'));
    return local;
  });
  const parts = plan.leaves.map(({node}, i) =>
    mechanicalComponent({definition: node, transition: providers[i].transition}));
  const handoffs = plan.links.map(({wire, path}) => {
    const transfer = model.handoff?.(wire, path);
    if (typeof transfer !== 'function')
      throw Error('Missing mechanical handoff: ' + wire.from + ' → ' + wire.to);
    return transfer;
  });
  return link(root, plan, parts, handoffs, options, providers);
}

// Compatibility for bottom-up construction. Only explicitly opaque providers
// stay atomic. Every bound subtree keeps its own links and leaf readiness.
export function bindAssembly(root, bindings, handoffFor, options) {
  const scope = group();
  for (const child of root.children) {
    const part = bindings.get(child.id);
    if (part?.definition !== child || part.id !== child.id) throw Error('No binding for ' + child.id);
    scope.children.set(child.id, scopes.get(part) ?? {part});
  }
  const plan = compile(root, {atomic: (_, path) => !!lookup(scope, path).part});
  const parts = plan.leaves.map(({path}) => lookup(scope, path).part);
  const handoffs = plan.links.map(({wire, path}) =>
    path.length === 1 ? handoffFor(wire) : lookup(scope, path).handoffs.get(wire));
  return link(root, plan, parts, handoffs, options);
}
