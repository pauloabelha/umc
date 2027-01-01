import {EventQueue} from '../event-queue.js';
import {marble} from './provider.js';

const byTime = (a,b) => a.time - b.time;
function fork(r) {
  return {
    state: {...r.state}, readyAt: {...r.readyAt}, steps: r.steps,
    events: r.events.fork(), outputs: r.outputs.slice(), now: r.now.slice(),
  };
}

function finish({events, now, outputs, ...r}, status, details) {
  const pending = now.reverse();
  while (events.peek()) pending.push(events.pop().event);
  return {...r, status, pending, outputs: outputs.sort(byTime), ...details};
}

// A wire always advances time, so an entire simultaneous set is known at
// this point. Independent leaves commute. The slot order stabilizes reporting.
function collect(r) {
  const time = r.events.peek().time;
  do { r.now.push(r.events.pop().event); } while (r.events.peek()?.time === time);
  if (r.now.length === 1) return true;
  r.now.sort((a,b) => a.component < b.component ? 1 : a.component > b.component ? -1 : 0);
  return !r.now.some((event,i) => i && r.now[i-1].component === event.component);
}

// Link once. A deterministic run owns one state table and one event heap.
// Providers see a single local state, never the mutable table of the network.
export function composeNetwork(components, wires, {maxEvents=1000, maxBranches=10000} = {}) {
  if (!Number.isSafeInteger(maxEvents) || maxEvents < 0 ||
      !Number.isSafeInteger(maxBranches) || maxBranches < 1) throw RangeError('Invalid exploration budget');
  const slots = new Map(components.map(c => [c.id, {part:c, links:new Map()}]));
  if (slots.size !== components.length) throw Error('Duplicate instance');
  for (const {from,to,handoff} of wires) {
    const source = slots.get(from.component);
    if (!source?.part.outlets.includes(from.port) ||
        !slots.get(to.component)?.part.inlets.includes(to.port) || typeof handoff !== 'function')
      throw Error('Invalid physical link');
    if (source.links.has(from.port)) throw Error('Implicit physical fan-out');
    source.links.set(from.port, {component:to.component, port:to.port, handoff});
  }

  function apply(r, slot, outcome) {
    const id = slot.part.id;
    r.state[id] = outcome.state;
    r.readyAt[id] = outcome.readyAt;
    r.steps++;
    for (const out of outcome.outputs) {
      const link = slot.links.get(out.port);
      if (!link) {
        r.outputs.push({...out, component:id});
        continue;
      }
      const arrival = link.handoff(out);
      if (!Number.isFinite(arrival?.time) || arrival.time <= out.time) throw Error('Invalid handoff');
      marble(arrival.marble);
      const event = {...arrival, component:link.component, port:link.port};
      r.events.push({time:event.time, event});
    }
  }

  function run(initial, arrivals = []) {
    // A pause retains the current trace and queue. New arrivals could change
    // a simultaneous set that was already checked before the pause.
    const resume = initial.status === 'running';
    if (!resume && initial.status !== undefined && initial.status !== 'ready')
      throw Error('Cannot resume ' + initial.status);
    if (resume && arrivals.length !== 0) throw Error('Cannot add arrivals while running');
    const steps = resume ? initial.steps : 0;
    if (resume && (!Number.isSafeInteger(steps) || steps < 0 ||
        !Array.isArray(initial.pending) || !initial.pending.length || !Array.isArray(initial.outputs)))
      throw Error('Invalid running snapshot');
    const events = new EventQueue();
    for (const event of resume ? initial.pending : arrivals) {
      if (!Number.isFinite(event.time)) throw Error('Invalid arrival');
      events.push({time:event.time, event});
    }
    const stack = [{
      state:{...initial.state}, readyAt:{...initial.readyAt}, steps, events, now:[],
      outputs:resume ? initial.outputs.slice() : [],
    }];
    const result = [];
    let branches = 1;
    while (stack.length) {
      const r = stack.pop();
      if (!r.now.length && !r.events.peek()) {
        let readyTime = 0;
        for (const t of Object.values(r.readyAt)) readyTime = Math.max(t,readyTime);
        result.push(finish(r,'ready',{readyTime}));
        continue;
      }
      if (r.steps - steps >= maxEvents) {
        result.push(finish(r,'running'));
        continue;
      }
      if (!r.now.length && !collect(r)) {
        result.push(finish(r,'unsupported-overlap'));
        continue;
      }
      const event = r.now.at(-1), id = event.component, slot = slots.get(id);
      if (!slot) throw Error('Unknown component ' + id);
      if (!Object.hasOwn(r.state,id) || !Number.isFinite(r.readyAt[id]))
        throw Error('Missing retained state or readiness');
      if (event.time < r.readyAt[id]) {
        result.push(finish(r,'unsupported-overlap'));
        continue;
      }
      const outcomes = slot.part.step(r.state[id], event);
      if (!outcomes.length) {
        result.push(finish(r,'inadmissible'));
        continue;
      }
      branches += outcomes.length - 1;
      if (branches > maxBranches) throw Error('Finite relation exploration budget exceeded');
      r.now.pop();
      for (let i=0; i<outcomes.length; i++) {
        const next = i === outcomes.length-1 ? r : fork(r);
        const outcome = outcomes[i];
        if (outcome.status === 'failed') result.push(finish(next,'failed',{failure:outcome}));
        else {
          apply(next,slot,outcome);
          stack.push(next);
        }
      }
    }
    return result;
  }
  return Object.freeze({run});
}
