import {validateFrames} from './socket.js';

// A port carries a collection of identified marbles. Material is inspected
// by local mechanisms, never by a wire. Each round executes one leaf contact
// per visitor, then transports discharged marbles to the next round.
const alphabet = Object.freeze(['B', 'C']);
const plans = new WeakMap();
const keys = Object.keys;
function name(s) {
  if (typeof s !== 'string' || !s || s.includes('.') || Object.hasOwn(Object.prototype, s))
    throw Error('Invalid socket name ' + s);
  return s;
}
function checkToken(token) {
  if (typeof token?.id !== 'string' || !token.id || !alphabet.includes(token.material))
    throw Error('Marble needs an identity and B or C material');
}
function ports(list) {
  const names = list.map(name);
  if (new Set(names).size !== names.length) throw Error('Repeated port');
  return Object.freeze(names);
}
const types = (names) => Object.freeze(Object.fromEntries(names.map((k) => [k, alphabet])));
function contract({id, kind, inputs, outputs, ...meta}) {
  inputs = ports(inputs);
  outputs = ports(outputs);
  if (inputs.some((k) => outputs.includes(k))) throw Error('Input and output need distinct names');
  const heights = Object.fromEntries(
    Object.entries(meta.frames ?? {}).map(([port, f]) => [port, f.position[1]]),
  );
  return {
    heights,
    state: 'None',
    transition: '',
    geometry: '',
    limits: '',
    source: '',
    lessonId: null,
    ...meta,
    id: name(id),
    kind,
    inputs,
    outputs,
    inputTypes: types(inputs),
    outputTypes: types(outputs),
    session(state) {
      return session(this, state);
    },
    initialState() {
      return initialState(this);
    },
    step(arrivals, state, options) {
      return step(this, arrivals, state, options);
    },
  };
}

export function leaf({initial = null, held = [], receive, commutes = false, ...spec}) {
  if (typeof receive !== 'function') throw Error('Missing local transition');
  held.forEach(checkToken);
  const node = Object.freeze({
    ...contract(spec),
    children: Object.freeze([]),
    wires: Object.freeze([]),
    level: 0,
  });
  plans.set(node, {receive, commutes, initial, held});
  return node;
}

function connect(node, children, wires) {
  const nodes = new Map(),
    routes = new Map(),
    sinks = new Map(),
    edges = new Set();
  const source = new Set(node.inputs.map((p) => node.id + '.' + p));
  node.outputs.forEach((p) => sinks.set(node.id + '.' + p, {port: p}));
  for (const child of children) {
    if (!plans.has(child) || nodes.has(child.id) || child.id === node.id)
      throw Error('Invalid or repeated child ' + child.id);
    nodes.set(child.id, child);
    child.outputs.forEach((p) => source.add(child.id + '.' + p));
    child.inputs.forEach((p) => sinks.set(child.id + '.' + p, {id: child.id, port: p}));
  }
  const occupied = new Set();
  const links = wires.map(({from, to, id = from}) => {
    if (!source.has(from) || !sinks.has(to)) throw Error('Invalid connection ' + from + ' → ' + to);
    if (routes.has(from) || edges.has(id)) throw Error('Repeated output or link ' + from);
    if (occupied.has(to)) throw Error('Use an explicit merge before ' + to);
    if (from.startsWith(node.id + '.') && !sinks.get(to).id)
      throw Error('An assembly must traverse a child');
    const [a, p] = from.split('.'),
      [b, q] = to.split('.');
    const first = nodes.get(a)?.frames?.[p],
      second = nodes.get(b)?.frames?.[q];
    if (first && second) validateFrames(first, second);
    const link = Object.freeze({id, from, to});
    routes.set(from, {...sinks.get(to), link});
    edges.add(id);
    occupied.add(to);
    return link;
  });
  for (const socket of source) if (!routes.has(socket)) throw Error('Unconnected output ' + socket);
  for (const p of node.outputs)
    if (!occupied.has(node.id + '.' + p)) throw Error('Unconnected public outlet ' + p);
  return {nodes, routes, children: Object.freeze([...children]), wires: Object.freeze(links)};
}

// A lazy build is useful for thousands of repeated rooms. Port checks occur
// once, before the first inspection or execution of that particular room.
export function compose({children, wires, build, pending = {}, seedChildren, ...spec}) {
  let layout;
  const resolve = () => {
    if (!layout) {
      const group = build ? build() : {children, wires};
      layout = connect(node, group.children, group.wires);
    }
    return layout;
  };
  const node = Object.freeze({
    ...contract(spec),
    get children() {
      return resolve().children;
    },
    get wires() {
      return resolve().wires;
    },
    get level() {
      return 1 + this.children.reduce((n, c) => Math.max(n, c.level), 0);
    },
  });
  plans.set(node, {resolve, pending, seedChildren});
  if (!build) resolve();
  return node;
}

// State belongs to an instance in a run. Large boards store untouched
// subtrees implicitly at their initial values. No copy is made on re-entry.
export function initialState(node) {
  const plan = plans.get(node);
  if (!plan) throw Error('Unknown assembly');
  if (plan.receive)
    return {id: node.id, value: structuredClone(plan.initial), held: structuredClone(plan.held)};
  const children = {},
    active = [];
  const seeded = plan.seedChildren?.map((id) => plan.resolve().nodes.get(id)) ?? node.children;
  for (const child of seeded) {
    const state = (children[child.id] = initialState(child));
    if (busy(state)) active.push(child.id);
  }
  return {id: node.id, children, pending: structuredClone(plan.pending), active};
}
const busy = (state) => state.active?.length || (state.pending && keys(state.pending).length);
const insert = (bag, key, token) => (bag[key] ??= []).push(token);
const outlets = (node) => Object.fromEntries(node.outputs.map((k) => [k, []]));

function unique(bag, ids) {
  for (const token of bag) {
    checkToken(token);
    if (ids.has(token.id)) throw Error('Duplicate marble ' + token.id);
    ids.add(token.id);
  }
}
function inventory(state, ids) {
  if (state.held) return unique(state.held, ids);
  for (const tokens of Object.values(state.pending)) unique(tokens, ids);
  for (const child of Object.values(state.children)) inventory(child, ids);
}

function contact(node, group, state, ctx) {
  const plan = plans.get(node),
    outputs = outlets(node);
  const visitors = Object.entries(group).flatMap(([input, tokens]) =>
    tokens.map((token) => ({input, token})),
  );
  if (
    visitors.length > 1 &&
    !(typeof plan.commutes === 'function' ? plan.commutes(visitors, state) : plan.commutes)
  ) {
    if (visitors.some(({token}) => !ctx.order.has(token.id)))
      throw Error('Explicit arrival schedule required at ' + node.id);
    visitors.sort((a, b) => ctx.order.get(a.token.id) - ctx.order.get(b.token.id));
  }
  for (const {input, token} of visitors) {
    const {output, emitted, value, held} = plan.receive({
      input,
      token,
      value: state.value,
      held: state.held,
    });
    if (output !== null && !node.outputs.includes(output))
      throw Error('Unknown outlet ' + node.id + '.' + output);
    if (output === null && emitted.length) throw Error('Discharge without an outlet');
    const remaining = new Set([...state.held, token]);
    for (const t of [...emitted, ...held])
      if (!remaining.delete(t)) throw Error('Marble identity changed at ' + node.id);
    if (remaining.size) throw Error('Lost marble at ' + node.id);
    const next = {id: node.id, value, held};
    ctx.events.push({id: node.id, input, token, output, emitted, before: state, after: next});
    if (output !== null) outputs[output].push(...emitted);
    state = next;
  }
  return {state, outputs};
}

function advance(node, group, state, ctx) {
  if (state.id !== node.id) throw Error('State belongs to ' + state.id + ', expected ' + node.id);
  const plan = plans.get(node);
  if (plan.receive) return contact(node, group, state, ctx);
  const {routes, nodes} = plan.resolve();
  const outputs = outlets(node),
    pending = {},
    children = {...state.children},
    active = [];
  const inbox = new Map(state.active.map((id) => [id, {}]));
  function deliver(id, port, token) {
    if (!nodes.get(id)?.inputs.includes(port)) throw Error('Bad pending input ' + id + '.' + port);
    if (!inbox.has(id)) inbox.set(id, {});
    insert(inbox.get(id), port, token);
  }
  function route(from, token) {
    const target = routes.get(from);
    if (!target || ctx.cut === from || ctx.cut === target.link.id)
      throw Error('Disconnected output ' + from);
    ctx.paths.push({...target.link, token});
    if (!target.id) outputs[target.port].push(token);
    else if (from.startsWith(node.id + '.')) deliver(target.id, target.port, token);
    else insert(pending, target.link.to, token);
  }
  for (const [socket, tokens] of Object.entries(state.pending)) {
    const [id, port] = socket.split('.');
    for (const token of tokens) deliver(id, port, token);
  }
  for (const [port, tokens] of Object.entries(group))
    for (const token of tokens) route(node.id + '.' + port, token);
  for (const [id, arrivals] of inbox) {
    const child = nodes.get(id);
    const result = advance(child, arrivals, children[id] ?? initialState(child), ctx);
    children[id] = result.state;
    if (busy(result.state)) active.push(id);
    for (const [port, tokens] of Object.entries(result.outputs))
      for (const token of tokens) route(id + '.' + port, token);
  }
  return {state: {id: node.id, pending, children, active}, outputs};
}

function waiting(node, state) {
  if (state.held) return !node.resident && state.held.length > 0;
  const {nodes} = plans.get(node).resolve();
  return Object.entries(state.children).some(([id, child]) => waiting(nodes.get(id), child));
}

export function step(node, arrivals = {}, state = initialState(node), {schedule = [], cut} = {}) {
  const ids = new Set();
  if (keys(arrivals).length) inventory(state, ids);
  for (const [input, tokens] of Object.entries(arrivals)) {
    if (!node.inputs.includes(input) || !Array.isArray(tokens))
      throw Error('Expected a marble collection at ' + node.id + '.' + input);
    unique(tokens, ids);
  }
  const order = new Map(schedule.map((id, i) => [id, i]));
  if (order.size !== schedule.length) throw Error('Repeated marble in schedule');
  const ctx = {order, cut, events: [], paths: []};
  const result = advance(node, arrivals, state, ctx);
  const ready = !busy(result.state);
  const status = !ready
    ? 'running'
    : Object.values(result.outputs).some((v) => v.length)
      ? 'pass'
      : waiting(node, result.state)
        ? 'waiting'
        : 'ready';
  return {...result, ready, status, events: ctx.events, paths: ctx.paths};
}

// One session owns the retained state, never the component definition.
// Run admits the collection once. Further rounds only advance what is
// already in the component. A bound pauses feedback with its state intact.
function session(component, initial = component.initialState()) {
  let state = initial;
  function advance(arrivals = {}, options) {
    const result = component.step(arrivals, state, options);
    state = result.state;
    return result;
  }
  return {
    get state() {
      return state;
    },
    step: advance,
    run(arrivals = {}, {limit = 512, ...options} = {}) {
      if (!Number.isSafeInteger(limit) || limit <= 0) throw Error('Expected a positive round limit');
      const outputs = outlets(component),
        events = [],
        paths = [];
      let result,
        rounds = 0;
      do {
        try {
          result = advance(rounds === 0 ? arrivals : {}, options);
        } catch (error) {
          // An unsuccessful contact cannot erase earlier completed rounds.
          if (rounds && error instanceof Error)
            error.completed = {...result, outputs, events, paths, rounds};
          throw error;
        }
        rounds++;
        for (const port of component.outputs) outputs[port].push(...result.outputs[port]);
        events.push(...result.events);
        paths.push(...result.paths);
      } while (!result.ready && rounds < limit);
      return {...result, outputs, events, paths, rounds};
    },
  };
}

// Seed an empty closed circuit at an actual inlet. The caller supplies a
// marble once, before the first round. No route or later call can re-seed it.
export function startAt(node, socket, token) {
  const state = initialState(node);
  const [target, input] = socket.split('.');
  checkToken(token);
  function launch(n, s) {
    for (const child of n.children) {
      if (child.id === target) {
        if (!child.inputs.includes(input) || target + '.' + input !== socket)
          throw Error('Unknown inlet ' + socket);
        insert(s.pending, socket, token);
        return true;
      }
      if (child.children.length && launch(child, (s.children[child.id] ??= initialState(child)))) {
        if (!s.active.includes(child.id)) s.active.push(child.id);
        return true;
      }
    }
    return false;
  }
  if (!launch(node, state)) throw Error('Unknown launch socket ' + socket);
  return state;
}

// An ideal wiring can retain the exact transition of an installed part
// without inheriting the old socket coordinates. Never mutate its instance.
export function unplace(node, id = node.id) {
  const plan = plans.get(node);
  if (!plan) throw Error('Unknown assembly');
  if (!plan.receive && id !== node.id) throw Error('Cannot rename an opaque board');
  if (!node.frames && !node.placement && id === node.id) return node;
  const copy = Object.freeze({
    ...node,
    id: name(id),
    frames: undefined,
    placement: undefined,
    heights: {},
  });
  plans.set(copy, plan);
  return copy;
}
